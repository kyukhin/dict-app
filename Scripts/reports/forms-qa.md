# Greek word forms: QA report

Written by `Scripts/build_forms.py` on every build of the forms step ([0136-word-forms.md](../../docs/specs/0136-word-forms.md)). Do not edit by hand.

## Snapshot

| Input | Pin |
|---|---|
| Greek subset | `Scripts/data/kaikki-el-20261001.jsonl.gz`, sha256 `9713b588476bcf2eced6dea1aa46ea686163403c347bb71d8c33367ece214dd5`, 85,425 lines |
| Dump | enwiktionary 2026-10-01, https://kaikki.org/dictionary/raw-wiktextract-data.jsonl.gz, 3,082,185,963 bytes, 11,121,531 lines, sha256 `784574cc577d333bbf9e659be38efa27e75e9bfc0a2a8c7ab2371bb5fec29b2d` |
| Frequency list (QA only) | https://raw.githubusercontent.com/hermitdave/FrequencyWords/072bbed282316a23651aa7068c7173aa7898cf80/content/2018/el/el_50k.txt, sha256 `7ec8f6de52c38f36a04add5d1613b116aed576e10c5e3b40d0001e8572de978c` |

## Counts

- Pages: 85,425 (29,449 lemma pages, 55,976 form pages)
- Lemmas: 27,352 (noun 14,370, adj 5,760, verb 3,934, name 1,813, adv 999, intj 115, num 79, pron 70, conj 53, character 51, symbol 42, prep 41, particle 14, article 7, det 4)
- Lemmas with a table: 21,998 (noun 13,342, adj 5,569, verb 1,863, name 1,178, pron 24, num 16, det 4, article 2)
- Table cells: 390,617; lookup rows: 247,478; lookup keys: 236,939, of which ambiguous (more than one lemma): 9,744; tag sets: 976
- Links: alt_of 3,147, form_of 67,463, gloss 461; aspect taken from the gloss: 5,232; unresolved targets: 388 (613 links); link spellings that are no cell of their lemma's table (`form_link`): 8,995

## Junk caught

| Rule | Caught | Samples |
|---|---|---|
| bare ending | 37 |  |
| cell of a pronoun table that mixes persons | 76 | εγώ@τα, γώ@τα, εσύ@τα, σύ@τα, αυτός@τα, αυτή@τα, αυτό@τα, εμείς@τα, μείς@τα, εσείς@τα, σείς@τα, αυτοί@τα |
| cell of a table declined from another word | 571 |  |
| cell split into its ' - ' variants (kept) | 1,088 | αγρυπνάω - αγρυπνώ@αγρυπνώ, αγρυπνάς - αγρυπνείς@αγρυπνώ, αγρυπνά - αγρυπνεί@αγρυπνώ, αγρυπνάμε - αγρυπνούμε@αγρυπνώ, αγρυπνάτε - αγρυπνείτε@αγρυπνώ, αγρυπνάτε - αγρυπνείτε@αγρυπνώ, αδικούμαι - αδικιέμαι@αδικώ, αδικείσαι - αδικιέσαι@αδικώ, αδικείται - αδικιέται@αδικώ, αδικούμαστε - αδικιόμαστε@αδικώ, αδικείστε - αδικιέστε@αδικώ, αδικούνται - αδικιούνται@αδικώ |
| cell tagged error-* | 220 | άπτομαι@άπτομαι, άπτεσαι@άπτομαι, απτόσουν@άπτομαι, άπτεται@άπτομαι, απτόταν@άπτομαι, απτόμαστε@άπτομαι, απτόμασταν@άπτομαι, απτόμαστε@άπτομαι, άπτεστε@άπτομαι, άπτεσθε@άπτομαι, απτόσασταν@άπτομαι, απτόσαστε@άπτομαι |
| link from a multi-word or non-Greek page | 1,206 | α-λα-καρτ → α λα καρτ, πινγκ-πονγκ → πινγκ πονγκ, - → Τ, αν- → ανα-, αν- → privative of α-, ... → Σ, ... → EI, π.μ. → προ μεσημβρίας, μ.μ. → μετά το μεσημέρι, μ.μ. → μετά μεσημβρίαν, αλά καρτ → α λα κάρτ, σ' → σε |
| link tagged error-* or future | 26 | γάτος → masculine form of of γάτα (gáta) (cat): tomcat, a male domes, οδηγήσεις → second-person singular perfective future of οδηγώ (odigó), ξέρει → third-person singular imperfective future of ξέρω (xéro), μπορούμε → first-person plural imperfective future of μπορώ (boró), πάει → third-person singular imperfective future of πάω (páo), πάει → third-person singular perfective future of πάω (páo), αρέσει → third-person singular imperfective future of αρέσω (aréso), αρέσει → third-person singular perfective future of αρέσω (aréso), γίνεται → inflection of γίνομαι (gínomai):, πέρδεστε → second-person plural present/future of πέρδομαι (pérdomai), πέρδονται → third-person plural present/future of πέρδομαι (pérdomai), πέρδεται → third-person singular present/future of πέρδομαι (pérdomai) |
| misspelt cell: final sigma inside the word | 367 | άφυλλοςος@άφυλλος, άφυλλοςη@άφυλλος, άφυλλοςο@άφυλλος, άφυλλοςοι@άφυλλος, άφυλλοςες@άφυλλος, άφυλλοςα@άφυλλος, άφυλλοςου@άφυλλος, άφυλλοςης@άφυλλος, άφυλλοςου@άφυλλος, άφυλλοςων@άφυλλος, άφυλλοςων@άφυλλος, άφυλλοςων@άφυλλος |
| misspelt cell: two accents | 341 | Βαλτιμόρή@Βαλτιμόρη, Βαλτιμόρής@Βαλτιμόρη, Βαλτιμόρή@Βαλτιμόρη, Βαλτιμόρή@Βαλτιμόρη, Τσικνοπέμπτή@Τσικνοπέμπτη, Τσικνοπέμπτές@Τσικνοπέμπτη, Τσικνοπέμπτής@Τσικνοπέμπτη, Τσικνοπέμπτών@Τσικνοπέμπτη, Τσικνοπέμπτή@Τσικνοπέμπτη, Τσικνοπέμπτές@Τσικνοπέμπτη, Τσικνοπέμπτή@Τσικνοπέμπτη, Τσικνοπέμπτές@Τσικνοπέμπτη |
| multi-word cell | 11,835 | ὁ Λεϊβνίτιος@Λεϊβνίτιος, οἱ Λεϊβνίτιοι@Λεϊβνίτιος, τοῦ Λεϊβνιτίου@Λεϊβνίτιος, τῶν Λεϊβνιτίων@Λεϊβνίτιος, τῷ Λεϊβνιτίῳ@Λεϊβνίτιος, τοῖς Λεϊβνιτίοις@Λεϊβνίτιος, τὸν Λεϊβνίτιον@Λεϊβνίτιος, τοὺς Λεϊβνιτίους@Λεϊβνίτιος, Derivations: relative superlative: ο + comparative forms: e.g. ο αγιότερος , etc.@άγιος, Derivations: relative superlative: ο + comparative forms: e.g. ο αγριότερος , etc.@άγριος, θα άγω@άγω, θα ‑αγάγω@άγω |
| multi-word or non-Greek lemma | 1,936 | 'συ/pron, ,δ/symbol, ,ε/symbol, ,ζ/symbol, ,η/num, -Ο/suffix, -άδα/suffix, -άδικο/suffix, -άκης/suffix, -άκι/suffix, -άκις/suffix, -άκλας/suffix |
| note or footnote mark stripped (kept) | 131 | μίαν (mían¹⁺²)@ένας, μίαν (mían¹⁺²)@ένας, αγριοκοιτάζω (αγριοκοιτάω →)@αγριοκοιτάζω, αεροφωτογραφίζω (αεροφωτογραφώ →)@αεροφωτογραφίζω, αλείφω (αλείβω →)@αλείφω, αναγεννιέστε(‑ιόσαστε)@αναγεννώ, αναδεύτε²@αναδεύω, αναθαρρεύω (compare → αναθαρρώ)@αναθαρρεύω, αναλίσκω (αναλώνω →)@αναλίσκω, αναμειχθώ²@αναμειγνύω, αναμείχθηκα²@αναμειγνύω, αναπαριστάνω (αναπαρασταίνω →)@αναπαριστάνω |
| placeholder or non-Greek cell | 10,687 | -@Άβα, -@Άννα, -@Ήρα, -@Όλγα, -@Αγάπια, -@Αγγέλα, -@Αθίγγανη, -@Αιθιοπίνα, -@Αμερικάνα, -@Αμπχάζια, -@Αμφιτρίτη, Αναξιμένoυς@Αναξιμένης |
| single-word future cell | 315 | έρπομε@έρπω, έλθω@έρχομαι, αγγίσω@αγγίζω, αγγιστώ@αγγίζω, αγιαστώ@αγιάζω, αγοροφέρνουμε@αγοροφέρνω, αδικιέμαι@αδικώ, αεροφωτογραφιστώ@αεροφωτογραφίζω, ακολουθιέμαι@ακολουθώ, ακοντισθώ@ακοντίζω, ακούομαι@ακούω, ακροασθώ@ακροάζομαι |
| stoplisted form | 13 |  |
| synonym gloss: a meaning, no link | 4 | παχύς: fat, a formal synonym of χοντρός (chontrós), ψωμάς: baker, informal synonym of αρτοποιός (artopoiós), φούρναρης , υποδηματοποιός: a formal synonym of of τσαγκάρης (tsagkáris): shoemaker, cob, σιδερίτης: formal term, synonym of τσάι του βουνού (tsái tou vounoú): i |

### Tables declined from another word (40, all)

Κωσταντής (name): Κωνσταντής, …, Νοτιοαφρικάνος (noun): Ρουαντέζος, …, άλεστος (adj): αλεσμένος, …, αγκιστρωμένος (verb): αγκριστρωμένος, …, αισώπειος (adj): ος, …, αλυσοδέσμιος (adj): αλυσοδεμένος, …, αμνήστευση (noun): αμνηστία, …, αμοίραστος (adj): αδιαμοίραστος, …, ανεκτέλεστος (adj): ανεκτίμητος, …, ανερώτευτος (adj): ανέραστος, …, ανθόσπαρτος (adj): ανθοσκέπαστος, …, αντίθεος (noun): αθεϊστής, …, αντιρατσιστικός (adj): αντιπροστατευτικός, …, απολιτικός (adj): αντιπολιτικός, …, απόκλιση (noun): αγιογράφος, …, αργυρώνητος (adj): αργυρόηχος, …, αργόστροφος (adj): αργοκίνητος, …, ασαβούρωτος (adj): ανερμάτιστος, …, ασπράδα (noun): ασπάδα, …, ατροπολόγητος (adj): ατοπολόγητος, …, αττικιστής (noun): μιμητής, …, βάβουλας (noun): βαβούρα, …, εξάεδρος (adj): εξάπλευρος, …, κολοβός (adj): αναληπτικός, …, κουτορνίθι (noun): κουτορίθι, …, κρεατομηχανή (noun): μηχανή, …, μελεαγρίδα (noun): πετροπέρδικα, …, μιμόδραμα (noun): μελόδραμα, …, μοζαμβικανός (adj): μαροκινός, …, μουρμούρισμα (noun): μουμούρισμα, …, μπαρμπέρικο (noun): μπαρμμπέρικο, …, μπουμπούκα (noun): ντουντούκα, …, ουνουνέξιο (noun): ουνουνπέντιο, …, πανσέληνος (noun): πανσέλινος, …, τακτισμός (noun): τροπισμός, …, τσιχλαηδόνι (noun): τσίχλα, …, υπερβασίλειο (noun): αυτοκρατορία, …, υποσιτισμός (noun): υπερσιτισμός, …, φημίζομαι (verb): φημισμένος, …, χουρμαδιά (noun): χοθρμαδιά, …

### Bare endings (37, all)

όνων@αιθεροβάμων, όνων@αιθεροβάμων, όνων@αιθεροβάμων, ούσης@αρχαΐζων, όντων@αρχαΐζων, ουσών@αρχαΐζων, όντων@αρχαΐζων, ανε@διαβαίνω, ώ@σαλπάρω, είς@σαλπάρω, εί@σαλπάρω, όμαστε@σαλπάρω, ούμε@σαλπάρω, όσαστε@σαλπάρω, ούν@σαλπάρω, ούνε@σαλπάρω, όμουν@σαλπάρω, όμουνα@σαλπάρω, ηκα@σαλπάρω, όσουν@σαλπάρω, όσουνα@σαλπάρω, ηκες@σαλπάρω, ότανε@σαλπάρω, ηκε@σαλπάρω, όμασταν@σαλπάρω, όμαστε@σαλπάρω, ήκαμε@σαλπάρω, όσασταν@σαλπάρω, όσαστε@σαλπάρω, ήκατε@σαλπάρω, όντουσαν@σαλπάρω, ηκαν@σαλπάρω, ήκαν@σαλπάρω, ήκανε@σαλπάρω, εί@σαλπάρω, όμαστε@συνθέτω, όσαστε@συνθέτω

### Stoplist hits (13, all)

- είτε in the table of έλκω (verb)
- ο in the table of βάτος (noun)
- του in the table of βάτος (noun)
- τον in the table of βάτος (noun)
- τους in the table of βάτος (noun)
- αν in the table of διαβαίνω (verb)
- ο in the table of καλύπτω (verb)
- ο in the table of σέρνω (verb)
- είτε in the table of σαλπάρω (verb)
- όταν in the table of σαλπάρω (verb)
- είτε in the table of σαλπάρω (verb)
- θα → έχω (verb, gloss)
- θα → έχω (verb, gloss)

### Allowlist uses (4, all)

- παρά in the table of παράς (noun)
- παρά in the table of παράς (noun)
- παρά in the table of παράς (noun)
- παρά → παράς (noun, form_of)

### Table fixes (28, all; `Scripts/data/forms-fixes.tsv`)

- θυμήζω → θυμίζω (replace) in the table of θυμίζω: active first-person imperfective indicative present singular
- θυμήζεις → θυμίζεις (replace) in the table of θυμίζω: active imperfective indicative present second-person singular
- θυμήζει → θυμίζει (replace) in the table of θυμίζω: active imperfective indicative present singular third-person
- θυμήζουμε → θυμίζουμε (replace) in the table of θυμίζω: active first-person imperfective indicative plural present
- θυμήζομε → θυμίζομε (replace) in the table of θυμίζω: active first-person imperfective indicative plural present rare
- θυμήζετε → θυμίζετε (replace) in the table of θυμίζω: active imperfective indicative plural present second-person
- θυμήζουν → θυμίζουν (replace) in the table of θυμίζω: active imperfective indicative plural present third-person
- θυμήζουνε → θυμίζουνε (replace) in the table of θυμίζω: active imperfective indicative plural present third-person
- θυμήζαμε → θυμίζαμε (replace) in the table of θυμίζω: active first-person imperfect imperfective indicative plural
- θυμήζατε → θυμίζατε (replace) in the table of θυμίζω: active imperfect imperfective indicative plural second-person
- θυμήζαν → θυμίζαν (replace) in the table of θυμίζω: active imperfect imperfective indicative plural third-person
- θυμήζανε → θυμίζανε (replace) in the table of θυμίζω: active imperfect imperfective indicative plural third-person
- θυμήζετε → θυμίζετε (replace) in the table of θυμίζω: active imperative imperfective plural second-person
- θυμήζοντας → θυμίζοντας (replace) in the table of θυμίζω: active indeclinable participle present
- μαλώσε → μάλωσε (replace) in the table of μαλώνω: active imperative perfective second-person singular
- νύσταξε → νυστάξτε (replace) in the table of νυστάζω: active imperative perfective plural second-person
- πάω (present-only) in the table of πηγαίνω: active first-person imperfective indicative present singular
- πας (present-only) in the table of πηγαίνω: active imperfective indicative present second-person singular
- πάει (present-only) in the table of πηγαίνω: active imperfective indicative present singular third-person
- πάμε (present-only) in the table of πηγαίνω: active first-person imperfective indicative plural present
- πάτε (present-only) in the table of πηγαίνω: active imperfective indicative plural present second-person
- πάνε (present-only) in the table of πηγαίνω: active imperfective indicative plural present third-person
- παν (present-only) in the table of πηγαίνω: active imperfective indicative plural present third-person
- σερβιρίζοναι → σερβιρίζονται (replace) in the table of σερβίρω: imperfective indicative passive plural present third-person
- συμμμετείχε → συμμετείχε (replace) in the table of συμμετέχω: active indicative past perfective singular third-person
- συμμετάσχτε → συμμετάσχετε (first) in the table of συμμετέχω: active imperative perfective plural second-person
- υπάρξαμε → υπήρξαμε (first) in the table of υπάρχω: active first-person indicative past perfective plural
- υπάρξατε → υπήρξατε (first) in the table of υπάρχω: active indicative past perfective plural second-person

### Unresolved link targets (top 50)

ενδεδειγμένος (11), στρογγύλος (11), αβάς (8), αββάς (8), λυσιτελής (7), παρασύρω (7), γάτος (6), παραβάζω (6), συμπεριλαμβανόμενος (6), αγγαρείας (5), αγυιόπαις (5), εξελίσσομαι (5), πρωτομάρτυς (5), τετρακισεκατομμύριο (5), ψευδώνυμος (5), αποκλήωση (4), επισημαίνομαι (4), καουμπόικος (4), παρασέρνω (4), παρασημοφορούμαι (4), περισπώμενος (4), πο-πό (4), συλλαμβάνομαι (4), υποβάλλομαι (4), φέρι μποτ (4), ψαρής (4), Ωρίωνας (3), ήλιος m (3), αγκιό (3), αγριοτριαντάφυλλο (3), αλατοποθήκη (3), αμυχής (3), αποθεραπεύομαι (3), ασκεψία (3), βοοειδής (3), γκιό (3), δασύλλιο (3), δευτεραγωνιστής (3), διασώζομαι (3), διατίθεμαι (3), εξελίσσω (3), καθυστέρησης (3), κακάρισμα (3), πιόνιο (3), ρέμα (3), σταυρωμένος (3), συμπρωταγωνιστής (3), τριταγωνιστής (3), χαμομίλι (3), ψαρός (3)

## Coverage

| Gate | Measured | Needed | Result |
|---|---|---|---|
| Top-500 verbs covered | 96.4% | ≥ 95% | pass |
| Top-500 nouns covered | 95.4% | ≥ 90% | pass |
| Top-5,000 findable | 89.2% | ≥ 87% | pass |
| Stoplisted forms mapping to a verb | 0 | 0 | pass |
| Forms tables | 24.3 MB | ≤ 25 MB | pass |
| Table fixes (forms-fixes.tsv) whose wrong form is in the subset; a `present-only` form also its person's dependent (#390) | 28 of 28 | all | pass |

**Top-500 verbs**: covered 482 of 500 (96.4%): own table 437, via a linked lemma 45. Missing (18): συμβαίνει, συμβαίνω, υποθέτω, πυροβολώ, ξαναβλέπω, μέλλων, χαρούμενος, προηγούμενος, παρελθών, μεγαλώνω, λειτουργώ, αναλαμβάνω, μεθυσμένος, καταραμένος, επιτίθεμαι, έστω, ξεφεύγω, ξεπερνάω.

**Top-500 nouns**: covered 477 of 500 (95.4%): own table 468, via a linked lemma 9. Missing (23): ΝΑ, είναι, όχι, ναι, γιατί, εγώ, έτσι, δυο, δύο, σήμερα, πάλι, πιστεύω, αύριο, χθες, αντίο, αντρέ, ρε, ραντεβού, πάρτι, σεξ, πολλοί, ντετέκτιβ, μπαρ.

**Top-500 adjectives (reported, not gated)**: covered 485 of 500 (97.0%): own table 482, via a linked lemma 3. Missing (15): πανέ, σκατά, καφέ, πρώην, ιατρικός, μπλε, γκέι, επιπλέον, ενάντιος, επικεφαλής, τζιν, σέξι, ροζ, σούπερ, πνευματικός.

**Top-5,000 subtitle tokens**:

- headword: 1,944 (38.9%)
- via forms: 2,518 (50.4%)
- lemma missing from the dictionaries: 220 (4.4%): σας, μας, σ, απ, ακόμα, μ, μη, κοίτα, σένα, εσένα, ε, συνέβη, τ, χθες, συμβεί, εμάς, γύρω, εσάς, τζακ, πλέον, θ, τζον, ρωτήσω, όντως, μάικλ
- unknown: 275 (5.5%): γι, ΄, κ., vα, τo, κε, δρ., δεv, άλλον, σαμ, στ, τζο, υποτίθεται, οκ, τον., είvαι, τσάρλι, κου, τομ, φρανκ, μoυ, tι, πρεπε, δώσ, σα
- not Greek: 43 (0.9%): o, the, i, s, team, fbi, to, d, a, season, you, episode, t, apos, dna, and, h, of, ok, hey, oh, by, it, cia, for

## Size and table hashes

| Table | Rows | Bytes (dbstat) | sha256 of the rows in key order |
|---|---|---|---|
| `lemma` | 27,352 | 3,170,304 | `e57399c4ea3ee798431d4fcfff0333a16314ed4a7f39fd1c791df0213f55e963` |
| `tagset` | 976 | 106,496 | `334eecbb63c508cc3e255c87e8edfbb6e7c6be23a2a18a89fb4790af4027436f` |
| `paradigm` | 390,617 | 12,967,936 | `5024243b58b863ec09c86cdbea4e0e07bfd8057a4c8808a3cc170435abdc0f9e` |
| `form_lookup` | 247,478 | 7,806,976 | `3709dccacc87001d94e109555d65d1c8e79cdccb142261cf89b3bbfd1150ae63` |
| `form_link` | 8,995 | 249,856 | `8fb3f4bcb62575f3d94650d7bc12726a7dc7f5c19a80c2a8d02d1a83c55729ab` |
| total | | 24,301,568 | |
