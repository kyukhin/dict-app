#!/bin/bash
# CI steps (docs/specs/0017-ci.md). The workflow calls one step per GitHub step.
# `ci.sh all` runs the same steps on a Mac without GitHub.
#
#   ci.sh preflight | repo | assets | build | test | release | summary | all
#
# Environment:
#   LIBREDICT_TEST_LOCK        Path of the lock file shared with the local test runners (required).
#   RUNNER_WORKSPACE           Parent of the CI folder `ci/` (runner). Default: $TMPDIR.
#   GITHUB_RUN_ID/_ATTEMPT     Name the run folder and the simulator. `all` makes an id when unset.
#   LIBREDICT_CI_LOAD_WAIT_MIN Minutes to wait for a 1-minute load average under 30 (default 30).
#   LIBREDICT_CI_RELEASE_CHECK 1: `all` also runs step 7.
#
# The xcodebuild output goes into files. Everything this script prints goes through scrub().
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CI="${RUNNER_WORKSPACE:-${TMPDIR:-/tmp}}/ci"
STEP="${1:-}"
if [ -z "${GITHUB_RUN_ID:-}" ]; then
  if [ "$STEP" = all ]; then GITHUB_RUN_ID="local-$(date +%Y%m%d%H%M%S)"; else GITHUB_RUN_ID=local; fi
fi
ATTEMPT="${GITHUB_RUN_ATTEMPT:-1}"
RUN="$CI/runs/$GITHUB_RUN_ID-$ATTEMPT"
DD="$CI/dd"
SPM="$CI/spm"
LOCK="${LIBREDICT_TEST_LOCK:-}"
SIM_NAME="libredict-ci-$GITHUB_RUN_ID-$ATTEMPT"
BUNDLE_ID=com.kyukhin.DictApp
LOCK_WAIT_MIN=160   # lock 160 + load 30 + simulator 5 + unit 20 + smoke 25 = 240 min, under the 255 min step limit
LOAD_WAIT_MIN="${LIBREDICT_CI_LOAD_WAIT_MIN:-30}"
LOAD_MAX=30
UNIT_TIMEOUT=1200
SMOKE_TIMEOUT=1500
SMOKE_TESTS="FreshInstallTests/testEnglishWorksOffline
WelcomeFlowTests/testDownloadSpanishThenSearch
SearchFlowTests/testSearchToDefinitionNavigation
NavigationTests/testCompleteTabCycle
InflectionTableTests/testVerbMainAndAllForms
SessionFlowTests/testSessionDueThenNew
ConjugationDrillFlowTests/testA1DrillAsksA1Tenses
VersionDisplayTests/testVersionRowDisplaysAppVersion"

STATUS=""
DETAIL=""
MEM=""        # the step records of this process, tab separated, one per line (steps.tsv is a copy)
ANY_FAIL=0
CHILD=""
WATCHDOG=""
SIM=""
HAVE_LOCK=0

# ---- output: no local path reaches the public job log ----------------------

SCRUB_NAMES=""   # the Mac's names and the user name, also outside paths
for n in "$(hostname 2>/dev/null)" "$(hostname -s 2>/dev/null)" "$(scutil --get ComputerName 2>/dev/null)" "$(id -un 2>/dev/null)"; do
  case "$n" in *"|"*|*"&"*|*"\\"*) continue ;; esac
  [ "${#n}" -ge 4 ] && SCRUB_NAMES="${SCRUB_NAMES}s|$n|<name>|g;"
done
unset n

# sed_lit <text>: the text as a sed pattern that matches it literally (with | as the delimiter).
sed_lit() { printf '%s' "$1" | sed -e 's/[][\.*^$|/&]/\\&/g'; }

scrub() {
  local f
  f="s|$(sed_lit "$ROOT")|<repo>|g;"   # first: a checkout outside $HOME and $CI must not reach the log
  [ -n "$LOCK" ] && f="${f}s|$(sed_lit "$LOCK")|<lock>|g;"
  sed -e "${f}s|$(sed_lit "$CI")|<ci>|g;s|$(sed_lit "$HOME")|~|g;s|/Users/[^/ ]*|~|g;$SCRUB_NAMES"
}
say() { printf '%s\n' "$*" | scrub; }

# ---- small helpers ----------------------------------------------------------

kill_tree() {
  local p
  for p in $(pgrep -P "$1" 2>/dev/null); do kill_tree "$p"; done
  kill "$1" 2>/dev/null
}

tree_pids() { local p; echo "$1"; for p in $(pgrep -P "$1" 2>/dev/null); do tree_pids "$p"; done; }

alive() { case "$(ps -o stat= -p "$1" 2>/dev/null)" in "" | Z*) return 1 ;; esac; }

# stop_tree <pid>: TERM the process and its descendants, wait up to 20 s for all of them, then KILL
# the rest and wait 5 s more. Then reap the process, if it is a child of this shell.
stop_tree() {
  local pids p n=0 live
  pids=$(tree_pids "$1")
  for p in $pids; do kill "$p" 2>/dev/null; done
  while :; do
    live=""
    for p in $pids; do alive "$p" && live="$live $p"; done
    [ -z "$live" ] && break
    n=$((n + 1))
    [ $n -eq 21 ] && for p in $live; do kill -9 "$p" 2>/dev/null; done
    [ $n -gt 26 ] && break
    sleep 1
  done
  alive "$1" || wait "$1" 2>/dev/null
}

# with_timeout <seconds> <command...>: output goes where the caller sends it. Returns 124 on timeout.
# The command runs in the background, so a trapped signal ends the wait at once.
with_timeout() {
  local secs=$1 rc mark
  shift
  mark="$RUN/.timeout.$$"
  rm -f "$mark" 2>/dev/null
  "$@" &
  CHILD=$!
  ( sleep "$secs"; : > "$mark"; stop_tree "$CHILD" ) >/dev/null 2>&1 9>&- &
  WATCHDOG=$!
  wait "$CHILD"; rc=$?
  if [ -e "$mark" ]; then
    wait "$WATCHDOG" 2>/dev/null   # timed out: it is still ending the descendants (TERM, then KILL)
  else
    kill_tree "$WATCHDOG"
    wait "$WATCHDOG" 2>/dev/null
  fi
  CHILD=""; WATCHDOG=""
  if [ -e "$mark" ]; then rm -f "$mark" 2>/dev/null; return 124; fi
  return $rc
}

pause() { sleep "$1" 9>&- & CHILD=$!; wait "$CHILD"; CHILD=""; }

# The result of a step lives in MEM. A step that cannot write steps.tsv fails, so a full or
# read-only disk never turns a run green. details.txt, failed.txt and the summary are best effort.
step_status() { { cat "$RUN/steps.tsv" 2>/dev/null; printf '%s' "$MEM"; } | awk -F'\t' -v n="$1" '$1==n{s=$2} END{print s}'; }
steps_data() { if [ -n "$MEM" ]; then printf '%s' "$MEM"; else cat "$RUN/steps.tsv" 2>/dev/null; fi; }
# The braces hide the shell's own error message, which names a local path.
detail() { { printf '%s\n' "$*" >> "$RUN/details.txt"; } 2>/dev/null; return 0; }
fail_line() { { printf '%s: %s\n' "$1" "$2" >> "$RUN/failed.txt"; } 2>/dev/null; return 0; }
prepare_run() { { mkdir -p "$RUN" && : >> "$RUN/steps.tsv"; } 2>/dev/null; }

run_step() { # <name> <function>
  local start=$SECONDS rc secs
  STATUS=""; DETAIL=""
  "$2"; rc=$?
  [ -z "$STATUS" ] && { [ $rc -eq 0 ] && STATUS=ok || STATUS=FAIL; }
  secs=$((SECONDS - start))
  if ! { printf '%s\t%s\t%s\t%s\n' "$1" "$STATUS" "$secs" "$DETAIL" >> "$RUN/steps.tsv"; } 2>/dev/null; then
    STATUS=FAIL; DETAIL="${DETAIL:+$DETAIL; }steps.tsv is not writable"
  fi
  MEM="${MEM}$(printf '%s\t%s\t%s\t%s' "$1" "$STATUS" "$secs" "$DETAIL")"$'\n'
  say "step $1: $STATUS (${secs} s) $DETAIL"
  [ "$STATUS" = FAIL ] || return 0
  ANY_FAIL=1
  return 1
}

load1() { uptime | sed 's/.*load averages*: //' | awk '{gsub(",", ".", $1); print int($1)}'; }

# ---- the test lock: a kernel lock, shared with the local runners (xctest_lock.sh) ----

# File descriptor 9 holds the lock (a blocking flock through Python's fcntl: lockf(1) busy-waits on a
# descriptor). The kernel drops it when the last process
# that has the descriptor open ends, also after kill -9, so no lock is ever stale. The test
# processes inherit the descriptor, so the lock stays while one of them runs.
# Returns 0 with the lock, 1 when the wait ran out, 2 when the lock file cannot be opened.
lock_take() {
  local t0=$SECONDS rc
  mkdir -p "$(dirname "$LOCK")" 2>/dev/null
  { exec 9>>"$LOCK"; } 2>/dev/null || return 2
  python3 -I -c 'import fcntl,signal,sys;signal.signal(signal.SIGALRM,lambda*a:sys.exit(1));signal.alarm(int(sys.argv[1]));fcntl.flock(9,fcntl.LOCK_EX)' $((LOCK_WAIT_MIN * 60)) &
  CHILD=$!
  wait "$CHILD"; rc=$?
  CHILD=""
  if [ $rc -ne 0 ]; then exec 9>&-; return 1; fi
  HAVE_LOCK=1
  LOCK_WAITED=$((SECONDS - t0))
  return 0
}

lock_release() {
  exec 9>&-
  HAVE_LOCK=0
}

# ---- the simulator: CI creates, uses and deletes only its own ---------------

sim_delete_old() { # with the lock: each simulator named libredict-ci-*
  local id
  for id in $(xcrun simctl list devices 2>/dev/null | sed -n -E 's/^ +libredict-ci-[^ ]+ \(([0-9A-F-]{36})\).*/\1/p'); do
    xcrun simctl shutdown "$id" >/dev/null 2>&1
    xcrun simctl delete "$id" >/dev/null 2>&1
  done
}

# The order matters: the test child and its descendants end first (bounded wait, then KILL), then the
# simulator goes, then the lock. Another runner never starts while a test process of this run lives.
test_cleanup() {
  [ -n "$WATCHDOG" ] && stop_tree "$WATCHDOG"   # else it kills a stranger's pid when its time is up
  [ -n "$CHILD" ] && stop_tree "$CHILD"
  WATCHDOG=""; CHILD=""
  if [ -n "$SIM" ]; then
    xcrun simctl shutdown "$SIM" >/dev/null 2>&1
    xcrun simctl delete "$SIM" >/dev/null 2>&1
    SIM=""
  fi
  lock_release
}

# A setup failure after the lock is taken frees the lock now, not when the script exits.
test_abort() { test_cleanup; trap - EXIT INT TERM; }

# ---- step 2: preflight --------------------------------------------------------

step_preflight() {
  local bad="" xv xb free
  if ! { mkdir -p "$RUN" && : > "$RUN/steps.tsv" && : > "$RUN/details.txt" && : > "$RUN/failed.txt"; } 2>/dev/null; then
    DETAIL="cannot write the run folder"; return 1
  fi

  xv=$(xcodebuild -version 2>/dev/null | sed -n 1p)
  case "$xv" in "Xcode 27."*) ;; *) bad="$bad; Xcode is not 27.x ($xv)"; fail_line preflight "Xcode is not 27.x" ;; esac
  xcrun simctl list runtimes available 2>/dev/null | grep -Eq 'SimRuntime\.iOS-27-2( |$)' ||
    { bad="$bad; iOS 27.2 runtime missing"; fail_line preflight "iOS 27.2 runtime missing"; }
  xcrun simctl list devicetypes 2>/dev/null | grep -q 'SimDeviceType\.iPhone-17)' ||
    { bad="$bad; iPhone 17 missing"; fail_line preflight "iPhone 17 device type missing"; }
  mkdir -p "$CI" 2>/dev/null
  free=$(df -Pk "$CI" 2>/dev/null | awk 'NR==2{print int($4/1048576)}')
  [ "$free" -ge 20 ] || { bad="$bad; disk has ${free} GB free"; fail_line preflight "disk has ${free} GB free, under 20 GB"; }
  case "$LOCK" in
    /?*/?*) case "$LOCK" in "$ROOT"/*) bad="$bad; lock inside the repository"; fail_line preflight "LIBREDICT_TEST_LOCK is inside the repository" ;; esac ;;
    *) bad="$bad; LIBREDICT_TEST_LOCK not set"; fail_line preflight "LIBREDICT_TEST_LOCK is not set (an absolute path)" ;;
  esac

  # Caches: DerivedData and the SPM checkouts go when over 20 GB or when Xcode changed.
  xb=$(xcodebuild -version 2>/dev/null | sed -n 2p)
  if [ -d "$DD" ] || [ -d "$SPM" ]; then
    if [ "$(cat "$CI/xcode-build" 2>/dev/null)" != "$xb" ] ||
       [ "$(du -sk "$DD" "$SPM" 2>/dev/null | awk '{s+=$1} END{print int(s/1048576)}')" -ge 20 ]; then
      rm -rf "$CI/dd" "$CI/spm" 2>/dev/null
      detail "caches: deleted (Xcode changed or over 20 GB)"
    fi
  fi
  { printf '%s\n' "$xb" > "$CI/xcode-build"; } 2>/dev/null
  mkdir -p "$DD" "$SPM" 2>/dev/null
  # Runs older than 14 days.
  find "$CI/runs" -mindepth 1 -maxdepth 1 -mtime +14 -exec rm -rf {} + 2>/dev/null

  DETAIL="$xv, $free GB free"
  [ -z "$bad" ] || { DETAIL="${bad#; }"; return 1; }
}

# ---- steps 3 and 4: checks ----------------------------------------------------

step_repo() {
  ( cd "$ROOT" && python3 -I Scripts/check_repo.py && python3 -I Scripts/check_repo.py --selftest ) > "$RUN/repo.log" 2>&1
  local rc=$?
  [ $rc -eq 0 ] || grep -v '^[[:space:]]*$' "$RUN/repo.log" 2>/dev/null | head -20 | while IFS= read -r l; do fail_line repo "$l"; done
  return $rc
}

step_assets() {
  ( cd "$ROOT" && python3 -I Scripts/check_release_assets.py --local ) > "$RUN/assets.log" 2>&1
  local rc=$?
  [ $rc -eq 0 ] || grep -v '^[[:space:]]*$' "$RUN/assets.log" 2>/dev/null | head -20 | while IFS= read -r l; do fail_line assets "$l"; done
  return $rc
}

# ---- step 5: build ------------------------------------------------------------

step_build() {
  if [ "$(step_status preflight)" != ok ]; then STATUS=skipped; DETAIL="preflight failed"; return 0; fi
  local rc w
  rm -rf "$RUN/build.xcresult" 2>/dev/null
  cd "$ROOT/DictApp" 2>/dev/null || return 1
  with_timeout 2400 nice -n 10 xcodebuild build-for-testing -project DictApp.xcodeproj -scheme DictApp \
    -destination 'generic/platform=iOS Simulator' -derivedDataPath "$DD" -clonedSourcePackagesDirPath "$SPM" \
    -resultBundlePath "$RUN/build.xcresult" CODE_SIGNING_ALLOWED=NO -onlyUsePackageVersionsFromResolvedFile > "$RUN/build.log" 2>&1
  rc=$?
  # A warning is a line that starts with `<file>:<line>:<col>: warning:`, `ld: warning:` or `warning:`.
  local warn='^((/.*|[^[:space:]]+):[0-9]+:[0-9]+: |ld: )?warning: '
  w=$(grep -E "$warn" "$RUN/build.log" 2>/dev/null | sort -u | wc -l | tr -d ' ')
  if [ $rc -ne 0 ]; then
    [ $rc -eq 124 ] && fail_line build "timed out after 40 min"
    grep -E ': error: |\*\* (TEST )?BUILD FAILED' "$RUN/build.log" 2>/dev/null | sort -u | head -20 | while IFS= read -r l; do fail_line build "$l"; done
    grep -q '^build: ' "$RUN/failed.txt" 2>/dev/null || fail_line build "exit $rc, no error line in the build log"
    return 1
  fi
  if [ "$w" -gt 0 ]; then
    grep -E "$warn" "$RUN/build.log" | sort -u | head -20 | while IFS= read -r l; do fail_line build "$l"; done
    DETAIL="$w compiler warnings"
    return 1
  fi
  DETAIL="0 warnings"
}

# ---- step 6: tests (the lock, the simulator, unit tests, UI smoke) ------------

step_test() {
  local rc t n log start remaining why ran flakes=0 smoke_fail=0 smoke_ok=0 unit_rc i xcb
  if [ "$(step_status build)" != ok ]; then STATUS=skipped; DETAIL="build did not pass"; return 0; fi
  [ -n "$LOCK" ] || { fail_line test "LIBREDICT_TEST_LOCK is not set"; return 1; }

  trap 'test_cleanup; exit 130' INT TERM
  trap test_cleanup EXIT
  lock_take; rc=$?
  if [ $rc -ne 0 ]; then
    if [ $rc -eq 2 ]; then
      fail_line test "cannot open the lock file (LIBREDICT_TEST_LOCK is a folder, or not writable)"
      DETAIL="test lock not usable"
    else
      fail_line test "test lock busy for $LOCK_WAIT_MIN min"
      DETAIL="test lock busy"
    fi
    return 1
  fi
  detail "lock wait: ${LOCK_WAITED} s"

  # With the lock: wait for a calm Mac (1-minute load under $LOAD_MAX), then run anyway.
  i=0
  while [ "$(load1)" -ge "$LOAD_MAX" ] && [ $i -lt $((LOAD_WAIT_MIN * 2)) ]; do pause 30; i=$((i + 1)); done
  detail "load at start: $(load1) (waited $((i * 30)) s)"

  sim_delete_old
  SIM=$(xcrun simctl create "$SIM_NAME" com.apple.CoreSimulator.SimDeviceType.iPhone-17 com.apple.CoreSimulator.SimRuntime.iOS-27-2 2>"$RUN/sim.log")
  if [ -z "$SIM" ]; then fail_line test "cannot create the simulator"; test_abort; return 1; fi
  xcrun simctl boot "$SIM" >> "$RUN/sim.log" 2>&1 || { fail_line test "cannot boot the simulator"; test_abort; return 1; }
  with_timeout 300 xcrun simctl bootstatus "$SIM" -b >> "$RUN/sim.log" 2>&1

  cd "$ROOT/DictApp" 2>/dev/null || { fail_line test "cannot enter the DictApp folder"; test_abort; return 1; }
  xcb=(-project DictApp.xcodeproj -scheme DictApp -destination "id=$SIM" -derivedDataPath "$DD")

  # Unit tests.
  start=$SECONDS
  rm -rf "$RUN/unit.xcresult" 2>/dev/null
  with_timeout $UNIT_TIMEOUT xcodebuild test-without-building "${xcb[@]}" -only-testing:DictAppTests \
    -resultBundlePath "$RUN/unit.xcresult" > "$RUN/unit.log" 2>&1
  unit_rc=$?
  n=$(grep -E '^[[:space:]]*Executed [0-9]+ tests?, with ' "$RUN/unit.log" 2>/dev/null | tail -1 |
    sed -E 's/.*Executed ([0-9]+) tests?, with ([0-9]+ tests? skipped and )?([0-9]+) failures?.*/\1 tests, \3 failed/')
  detail "unit: ${n:-no test count}, exit $unit_rc ($((SECONDS - start)) s)"
  if [ $unit_rc -ne 0 ]; then
    [ $unit_rc -eq 124 ] && fail_line unit "timed out after 20 min"
    { grep -E "error: -\[|: error: |Test [Cc]ase '.*' failed" "$RUN/unit.log" | sort -u | head -30 > "$RUN/unit.failed"
      [ -s "$RUN/unit.failed" ] || echo "exit $unit_rc, see unit.log" > "$RUN/unit.failed"
      while IFS= read -r l; do fail_line unit "$l"; done < "$RUN/unit.failed"; } 2>/dev/null
  fi

  # UI smoke: one run per test, the app uninstalled before each, one retry.
  local smoke_start=$SECONDS
  for t in $SMOKE_TESTS; do
    remaining=$((SMOKE_TIMEOUT - (SECONDS - smoke_start)))
    start=$SECONDS
    if [ $remaining -le 0 ]; then
      smoke_fail=$((smoke_fail + 1)); fail_line smoke "$t: not run, the smoke budget of 25 min is spent"; detail "smoke $t: not run"; continue
    fi
    log="$RUN/ui-$(echo "$t" | tr / -).log"
    xcrun simctl uninstall "$SIM" "$BUNDLE_ID" >/dev/null 2>&1
    rm -rf "$RUN/ui-$(echo "$t" | tr / -).xcresult" 2>/dev/null
    with_timeout $remaining xcodebuild test-without-building "${xcb[@]}" -only-testing:DictAppUITests/$t \
      -retry-tests-on-failure -test-iterations 2 \
      -resultBundlePath "$RUN/ui-$(echo "$t" | tr / -).xcresult" > "$log" 2>&1
    rc=$?
    why=""   # a pass needs one executed test and no skipped test
    if [ $rc -eq 0 ]; then
      ran=$(grep -Ec "Test [Cc]ase '.*' passed" "$log" 2>/dev/null)
      [ "${ran:-0}" -gt 0 ] || why="no test ran"
      ! grep -Eq "Test [Cc]ase '.*' skipped|[1-9][0-9]* tests? skipped" "$log" 2>/dev/null || why="a test was skipped"
    fi
    if [ $rc -eq 0 ] && [ -z "$why" ]; then
      if grep -Eq "Test [Cc]ase '.*' failed" "$log" 2>/dev/null; then
        flakes=$((flakes + 1)); detail "smoke $t: FLAKE, passed on the second try ($((SECONDS - start)) s)"
        fail_line flake "$t passed on the second try"
      else
        smoke_ok=$((smoke_ok + 1)); detail "smoke $t: pass ($((SECONDS - start)) s)"
      fi
    elif [ -n "$why" ]; then
      smoke_fail=$((smoke_fail + 1)); detail "smoke $t: FAIL, $why ($((SECONDS - start)) s)"
      fail_line smoke "$t: $why"
    else
      smoke_fail=$((smoke_fail + 1)); detail "smoke $t: FAIL, exit $rc ($((SECONDS - start)) s)"
      [ $rc -eq 124 ] && fail_line smoke "$t: timed out"
      fail_line smoke "$t failed twice"
      grep -E "error: -\[|: error: " "$log" 2>/dev/null | sort -u | head -5 | while IFS= read -r l; do fail_line smoke "$l"; done
    fi
  done
  detail "smoke: $smoke_ok pass, $flakes flake, $smoke_fail fail ($((SECONDS - smoke_start)) s)"

  test_cleanup
  trap - EXIT INT TERM
  DETAIL="unit ${n:-?}; smoke $((smoke_ok + flakes)) of 8 pass, $flakes flake"
  [ $unit_rc -eq 0 ] && [ $smoke_fail -eq 0 ]
}

# ---- step 7: release assets (dispatch with release_check) ---------------------

step_release() {
  local rc
  ( cd "$ROOT" && with_timeout 1200 python3 -I Scripts/check_release_assets.py ) > "$RUN/release.log" 2>&1
  rc=$?
  [ $rc -eq 0 ] || { grep -v '^[[:space:]]*$' "$RUN/release.log" 2>/dev/null | tail -20 | while IFS= read -r l; do fail_line release "$l"; done; }
  return $rc
}

# ---- step 8: summary (never fails) ----------------------------------------------

step_summary() {
  local out="$RUN/summary.md" n label text
  text=$({
    echo "## CI summary"
    echo
    echo "| # | Step | Result | Time | Note |"
    echo "|---|---|---|---|---|"
    for n in "2 preflight Preflight" "3 repo Repository checks" "4 assets Pack assets" "5 build Build" "6 test Tests" "7 release Release assets"; do
      set -- $n; local num=$1 key=$2; shift 2; label="$*"
      awk -F'\t' -v k="$key" -v num="$num" -v label="$label" '
        $1==k {st=$2; t=$3; d=$4; seen=1}
        END { if (seen) { if (st=="skipped") { st="skipped (" d ")"; d="" } printf "| %s | %s | %s | %s s | %s |\n", num, label, st, t, d }
              else if (k!="release") printf "| %s | %s | not run | | |\n", num, label }' <<< "$(steps_data)"
    done
    if [ -s "$RUN/details.txt" ]; then echo; echo "### Details"; echo; sed 's/^/- /' "$RUN/details.txt"; fi
    if [ -s "$RUN/failed.txt" ]; then echo; echo "### Failed lines"; echo; echo '```'; head -60 "$RUN/failed.txt"; echo '```'; fi
  } | scrub)
  { printf '%s\n' "$text" > "$out"; } 2>/dev/null   # best effort: the summary never fails
  printf '%s\n' "$text"
  [ -n "${GITHUB_STEP_SUMMARY:-}" ] && { printf '%s\n' "$text" >> "$GITHUB_STEP_SUMMARY"; } 2>/dev/null
  return 0
}

# ---- main -----------------------------------------------------------------------

case "$STEP" in
  summary) mkdir -p "$RUN" 2>/dev/null ;;
  preflight|repo|assets|build|test|release|all)
    prepare_run || { say "ci.sh: cannot write the run folder $RUN"; exit 1; } ;;
esac
case "$STEP" in
  preflight) run_step preflight step_preflight ;;
  repo)      run_step repo step_repo ;;
  assets)    run_step assets step_assets ;;
  build)     run_step build step_build ;;
  test)      run_step test step_test ;;
  release)   run_step release step_release ;;
  summary)   step_summary ;;
  all)
    run_step preflight step_preflight
    run_step repo step_repo
    run_step assets step_assets
    run_step build step_build
    run_step test step_test
    [ "${LIBREDICT_CI_RELEASE_CHECK:-0}" = 1 ] && run_step release step_release
    step_summary
    [ $ANY_FAIL -eq 1 ] && exit 1
    exit 0
    ;;
  *) echo "usage: ci.sh preflight|repo|assets|build|test|release|summary|all" >&2; exit 2 ;;
esac
