import Foundation

struct TestData {

    // Test words that should exist in the seed database
    static let searchTerms = [
        "apple",    // Common word with multiple definitions
        "test",     // Simple word for basic tests
        "example",  // Another reliable test word
        "word",     // Basic dictionary term
        "book"      // Common noun for testing
    ]

    // Expected partial content for verification
    static let expectedResults: [String: String] = [
        "apple": "fruit",
        "test": "procedure",
        "example": "thing",
        "word": "unit",
        "book": "written"
    ]

    // Test data for the My words (Learn) and history flows
    static let learnTestWords = ["apple", "test"]
    static let historyTestWords = ["example", "word", "book"]

    /// Issue #92 — language-pair keys as rendered on the Dictionary Order
    /// screen (`DictionaryGrouping.pairKey(forSource:)`): sorted ISO-639-3
    /// codes joined by `-`. One row / toggle / drag slot per pair.
    struct Pairs {
        static let english = "eng"        // wordnet
        static let russian = "eng-rus"    // openrussian
        static let spanish = "eng-spa"    // freedict-eng-spa + wordnet-spa-eng
        static let arabic = "arb-eng"     // wordnet-arb-eng
        static let greek = "ell-eng"      // freedict-ell-eng + wordnet-ell-eng + freedict-eng-ell + wordnet-eng-ell
        /// All bundled pairs (lookup set; not the on-screen order).
        static let all = [english, russian, spanish, arabic, greek]

        /// Underlying source IDs per pair (for `source_stripe_<source>` /
        /// badge assertions, which stay per source).
        static let sources: [String: [String]] = [
            english: ["wordnet"],
            russian: ["openrussian"],
            spanish: ["freedict-eng-spa", "wordnet-spa-eng"],
            arabic: ["wordnet-arb-eng"],
            // Issue #87: in (i) detail order (title direction first, then ID).
            greek: ["freedict-ell-eng", "wordnet-ell-eng", "freedict-eng-ell", "wordnet-eng-ell"],
        ]

        /// Issue #105 — the bundled import fixture's custom pair (not in `all`).
        static let importFixture = "custom:test_import_fixture"
    }

    /// 0134, #417: English headwords of En–El for the examples in the
    /// learned language, as the committed Greek pack gives them.
    struct Examples {
        /// With Greek learned: 5 Greek sentences of περιμένω.
        static let wait = "wait"
        /// wait's first example, as VoiceOver reads it in an English UI.
        static let waitFirst = "Περιμένετε ένα λεπτό. Wait a minute. From Tatoeba: glavkos and rpglover64"
        /// No Greek example whose English translation holds pull.
        static let pull = "pull"
    }

    /// Issue #91 — bundled source IDs used by the info-detail ids.
    struct Sources {
        static let wordnet = "wordnet"
        static let openrussian = "openrussian"
        static let wordnetSpaEng = "wordnet-spa-eng"
        static let freedictEngSpa = "freedict-eng-spa"
        static let wordnetArbEng = "wordnet-arb-eng"
        /// Issue #87 — the Greek pair's four sources.
        static let freedictEllEng = "freedict-ell-eng"
        static let wordnetEllEng = "wordnet-ell-eng"
        static let freedictEngEll = "freedict-eng-ell"
        static let wordnetEngEll = "wordnet-eng-ell"
        /// Issue #105 — source ID of `test_import_fixture.{json,sqlite}`.
        static let importFixture = "test_import_fixture"
    }

    // Timeout values for different operations
    struct Timeouts {
        static let short: TimeInterval = 2.0
        static let medium: TimeInterval = 5.0
        static let long: TimeInterval = 10.0
        /// Ceiling for a launch to the Search screen, cold or warm (Issue
        /// #138: every dictionary is searchable at once; the target is under
        /// 2 s, timed in `FreshInstallTests`). The first launch on a fresh
        /// simulator took 16 s and 19 s on a busy host, so 30 s failed at
        /// random (Issue #446). Waits end at once when the screen is up.
        static let launch: TimeInterval = 120.0
        /// A launch longer than this is logged as slow, though it passes.
        static let slowLaunch: TimeInterval = 30.0
    }
}
