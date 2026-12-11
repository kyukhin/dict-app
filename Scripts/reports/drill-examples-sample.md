# Drill examples: a sample for review

Written by `Scripts/drill_examples.py --sample` ([0134-example-sentences.md](../../docs/specs/0134-example-sentences.md), "Checks", 3). Do not edit by hand.

kyukhin reads the Greek, the English and the Russian. A wrong form or a wrong meaning: its cause is fixed, the rows it touched are generated again and a new sample is drawn. A Wiktionary row's Greek and English are Wiktionary's; its Russian is generated.

20 of the 269 rows of `Scripts/data/drill-examples/ell.tsv` that `3e25ae1`'s file does not hold, the rows the ticket adds (wiktionary 0, generated 269), drawn by `random.Random(int(sha256, 16)).sample(rows, 20)` with the file's sha256 `aaa1c373d0f2fc03ead7f446ce78f0e52b9c505cadd42bae517ddeacf2a108f3`, so nobody picks them; in id order.

| # | id | Source | Cell | Greek | English | Russian | Skip it replaces |
|---|---|---|---|---|---|---|---|
| 1 | 2000023408 | generated | αγριεύω · Present · passive · εσείς | Εσείς **αγριεύεστε** όταν ακούτε βροντές; | Do you get frightened when you hear thunder? | Вы пугаетесь, когда слышите гром? | passive αγριεύομαι means "get frightened, startled", a sense outside the list's "become wild, make angry" |
| 2 | 2000023443 | generated | ασφαλίζω · Future: continuous form · passive · εσύ | Στη νέα σου δουλειά **θα ασφαλίζεσαι** από την εταιρεία; | At your new job, will you be insured by the company? | На новой работе ты будешь страховаться через компанию? | ασφαλίζομαι means 'get insured', not the list sense 'to secure' |
| 3 | 2000023446 | generated | ασφαλίζω · Present · passive · εγώ | Εδώ και χρόνια **ασφαλίζομαι** σε ιδιωτική εταιρεία. | I have been insured with a private company for years. | Уже много лет я страхуюсь в частной компании. | the personal passive ασφαλίζομαι means "get insured", a sense outside the list's "to secure" |
| 4 | 2000023456 | generated | αφαιρώ · Future: continuous form · passive · εγώ | Αν δεν κοιμηθώ απόψε, αύριο **θα αφαιρούμαι** συνέχεια. | If I don't sleep tonight, tomorrow I'll keep getting distracted. | Если я не посплю этой ночью, завтра я буду постоянно отвлекаться. | αφαιρούμαι for a person means "be absent-minded", not "subtract" |
| 5 | 2000023462 | generated | αφαιρώ · Subjunctive: continuous form (να) · passive · εμείς | Είναι φυσικό **να αφαιρούμαστε** όταν το μάθημα είναι βαρετό. | It's natural for us to get distracted when the lesson is boring. | Для нас естественно отвлекаться, когда урок скучный. | αφαιρούμαι for a person means "be absent-minded", not "subtract" |
| 6 | 2000023481 | generated | γυρίζω · Subjunctive: continuous form (να) · passive · αυτός | Η ταινία άρχισε **να γυρίζεται** στην Κρήτη τον Μάιο. | The film started being shot in Crete in May. | Фильм начал сниматься на Крите в мае. | γυρίζομαι has no use in the list sense 'come back' (the active γυρίζω is intransitive there); γυρίζεται means 'is filmed' or 'is turned' |
| 7 | 2000023503 | generated | δοκιμάζω · Present · passive · εμείς | Με τους φίλους μου **δοκιμαζόμαστε** τώρα και στο τραγούδι. | My friends and I are now trying our hand at singing too. | Мы с друзьями теперь пробуем себя и в пении. | 1pl passive δοκιμαζόμαστε "we are put to the test" is formal only, no everyday use; present/imperfect homograph |
| 8 | 2000023505 | generated | δοκιμάζω · Present · passive · εσείς | Κυρία Ελένη, σε τι άλλο **δοκιμάζεστε** εκτός από τη μουσική; | Mrs Eleni, what else do you try your hand at besides music? | Госпожа Элени, в чём ещё вы пробуете себя, кроме музыки? | δοκιμάζεστε "you are tested" is bookish; "try on, taste" is the active δοκιμάζετε, and the form is also an imperative and an imperfect |
| 9 | 2000023507 | generated | δοκιμάζω · Subjunctive: continuous form (να) · passive · εμείς | Με την αδερφή μου προσπαθούμε **να δοκιμαζόμαστε** σε μεγάλους αγώνες. | My sister and I try to test ourselves in big competitions. | Мы с сестрой стараемся испытывать себя на больших соревнованиях. | δοκιμάζομαι with a person subject (be tested, suffer) is literary; no everyday sentence |
| 10 | 2000023508 | generated | δοκιμάζω · Subjunctive: continuous form (να) · passive · εγώ | Μου αρέσει **να δοκιμάζομαι** σε κάτι διαφορετικό κάθε χρόνο. | I like to try my hand at something different every year. | Мне нравится каждый год пробовать себя в чём-то другом. | δοκιμάζομαι with a person subject (be tested, suffer) is literary; no everyday sentence |
| 11 | 2000023523 | generated | επιστρέφω · Subjunctive: continuous form (να) · passive · αυτός | Κάθε ποδήλατο πρέπει **να επιστρέφεται** ως τις οχτώ το βράδυ. | Every bike must be returned by eight in the evening. | Каждый велосипед нужно возвращать до восьми вечера. | επιστρέφεται is only "is refunded, given back", not the list's "come back" |
| 12 | 2000023534 | generated | λογαριάζω · Subjunctive: continuous form (να) · passive · αυτοί | Ο καθηγητής είπε **να μη λογαριάζονται** τα πρώτα διαγωνίσματα. | The teacher said that the first tests should not count. | Учитель сказал, чтобы первые контрольные не засчитывались. | passive αυτοί of λογαριάζω after να: only the "count, be valid" sense, not calculate |
| 13 | 2000023544 | generated | μυρίζω · Subjunctive: continuous form (να) · passive · εσύ | Στη δουλειά μας πρέπει **να μυρίζεσαι** τα προβλήματα πριν έρθουν. | In our job you have to sense problems before they come. | В нашей работе ты должен чуять проблемы до того, как они придут. | μυρίζομαι is "get wind of, suspect" (μυρίστηκα κάτι), outside the list's "smell"; perceiving a smell is μυρίζω (να μυρίζεις) |
| 14 | 2000023546 | generated | ολοκληρώνω · Present · passive · εγώ | Με τη μουσική **ολοκληρώνομαι** ως άνθρωπος. | Through music I find fulfilment as a person. | В музыке я реализуюсь как человек. | a person as subject of ολοκληρώνομαι exists only as psychology jargon "feel fulfilled", not the list sense "complete, finish" |
| 15 | 2000023551 | generated | πίνω · Present · passive · εσύ | Όταν πεινάς, δεν **πίνεσαι** με τίποτα! | When you're hungry, you're completely unbearable! | Когда ты голодный, ты просто невыносим! | 2sg passive πίνεσαι lives only in slang δεν πίνεσαι "you are unbearable", not the "drink" sense |
| 16 | 2000023608 | generated | σκίζω · Subjunctive: continuous form (να) · passive · εμείς | Πρέπει **να σκιζόμαστε** για να κρατήσουμε το μαγαζί ανοιχτό. | We have to work flat out to keep the shop open. | Нам нужно вкалывать, чтобы магазин оставался открытым. | with a person σκίζομαι is slang "go all out" (σκιζόμαστε για την ομάδα), outside the list's "tear" |
| 17 | 2000023631 | generated | τρώω · Subjunctive: continuous form (να) · passive · εγώ | Δεν μου αρέσει **να τρώγομαι** με τους γείτονες. | I don't like squabbling with the neighbours. | Я не люблю ругаться с соседями. | passive τρώγομαι in the eat sense has no use for εγώ |
| 18 | 2000023632 | generated | τρώω · Subjunctive: continuous form (να) · passive · εσύ | Γιατί πρέπει **να τρώγεσαι** συνέχεια με τη μαμά σου; | Why do you have to keep squabbling with your mum? | Зачем тебе всё время ссориться с мамой? | passive τρώγομαι in the eat sense has no use for εσύ |
| 19 | 2000023636 | generated | φέρνω · Present · passive · εσύ | Μου **φέρνεσαι** σαν να είμαι μικρό παιδί! | You treat me as if I were a little child! | Ты обращаешься со мной как с маленьким ребёнком! | φέρνεσαι means only 'you behave' (colloquial for φέρεσαι), not the list sense 'bring' |
| 20 | 2000023655 | generated | χαρίζω · Subjunctive: continuous form (να) · passive · εσείς | Δεν πρέπει **να χαρίζεστε** στον Νίκο επειδή είναι μικρός. | You shouldn't go easy on Nikos because he's little. | Вам не стоит делать Никосу поблажки из-за того, что он маленький. | χαρίζομαι with a person means "go easy on someone", another sense; no use in the list sense |

## The sample as the reviewer read it (#388)

The reviewer gave the verdict on this sample on 2026-12-11 (0134, History).

`sample.py` drew this sample from `Scripts/data/drill-examples/ell.tsv` against `3e25ae1`. The repository's tool (`drill_examples.py --sample 20 --base`) draws the same 20 rows, but it shows no gloss and no sense. The data cells are code spans, and `**` marks the form of the cell.

**The round.** 894 selected lines: 269 new rows, 419 kept skips, 4 rows that failed a check, 38 rows the second pass skipped, 164 `not-sense` lines. The second pass read 307 rows and skipped 12.4%, against the expected 10% to 30%.

**The bar** (0134, The sample): at least 18 of the 20 rows fine and none wrong. A slang or wrong sense, here or in the verb list, sends all new rows of its verb back to skips. The 10 kept skips do not count against the bar.

**The seed**: `int(sha256, 16)` of `ell.tsv`, sha256 `aaa1c373d0f2fc03ead7f446ce78f0e52b9c505cadd42bae517ddeacf2a108f3`.

### New rows (20 of 269)

| # | id | Cell | Greek | English | Russian | Gloss | Sense | Skip it replaces |
|---|---|---|---|---|---|---|---|---|
| 1 | 2000023408 | `αγριεύω · Present · passive · εσείς` | `Εσείς **αγριεύεστε** όταν ακούτε βροντές;` | `Do you get frightened when you hear thunder?` | `Вы пугаетесь, когда слышите гром?` | `to roughen, to become wild, to make angry` | `to get frightened` | `passive αγριεύομαι means "get frightened, startled", a sense outside the list's "become wild, make angry"` |
| 2 | 2000023443 | `ασφαλίζω · Future: continuous form · passive · εσύ` | `Στη νέα σου δουλειά **θα ασφαλίζεσαι** από την εταιρεία;` | `At your new job, will you be insured by the company?` | `На новой работе ты будешь страховаться через компанию?` | `to secure` | `to get insured` | `ασφαλίζομαι means 'get insured', not the list sense 'to secure'` |
| 3 | 2000023446 | `ασφαλίζω · Present · passive · εγώ` | `Εδώ και χρόνια **ασφαλίζομαι** σε ιδιωτική εταιρεία.` | `I have been insured with a private company for years.` | `Уже много лет я страхуюсь в частной компании.` | `to secure` | `to get insured` | `the personal passive ασφαλίζομαι means "get insured", a sense outside the list's "to secure"` |
| 4 | 2000023456 | `αφαιρώ · Future: continuous form · passive · εγώ` | `Αν δεν κοιμηθώ απόψε, αύριο **θα αφαιρούμαι** συνέχεια.` | `If I don't sleep tonight, tomorrow I'll keep getting distracted.` | `Если я не посплю этой ночью, завтра я буду постоянно отвлекаться.` | `to subtract` | `to get distracted` | `αφαιρούμαι for a person means "be absent-minded", not "subtract"` |
| 5 | 2000023462 | `αφαιρώ · Subjunctive: continuous form (να) · passive · εμείς` | `Είναι φυσικό **να αφαιρούμαστε** όταν το μάθημα είναι βαρετό.` | `It's natural for us to get distracted when the lesson is boring.` | `Для нас естественно отвлекаться, когда урок скучный.` | `to subtract` | `to get distracted` | `αφαιρούμαι for a person means "be absent-minded", not "subtract"` |
| 6 | 2000023481 | `γυρίζω · Subjunctive: continuous form (να) · passive · αυτός` | `Η ταινία άρχισε **να γυρίζεται** στην Κρήτη τον Μάιο.` | `The film started being shot in Crete in May.` | `Фильм начал сниматься на Крите в мае.` | `to come back` | `to be filmed` | `γυρίζομαι has no use in the list sense 'come back' (the active γυρίζω is intransitive there); γυρίζεται means 'is filmed' or 'is turned'` |
| 7 | 2000023503 | `δοκιμάζω · Present · passive · εμείς` | `Με τους φίλους μου **δοκιμαζόμαστε** τώρα και στο τραγούδι.` | `My friends and I are now trying our hand at singing too.` | `Мы с друзьями теперь пробуем себя и в пении.` | `to try (in general); to taste (food)` | `to try one's hand at, to test oneself` | `1pl passive δοκιμαζόμαστε "we are put to the test" is formal only, no everyday use; present/imperfect homograph` |
| 8 | 2000023505 | `δοκιμάζω · Present · passive · εσείς` | `Κυρία Ελένη, σε τι άλλο **δοκιμάζεστε** εκτός από τη μουσική;` | `Mrs Eleni, what else do you try your hand at besides music?` | `Госпожа Элени, в чём ещё вы пробуете себя, кроме музыки?` | `to try (in general); to taste (food)` | `to try one's hand at, to test oneself` | `δοκιμάζεστε "you are tested" is bookish; "try on, taste" is the active δοκιμάζετε, and the form is also an imperative and an imperfect` |
| 9 | 2000023507 | `δοκιμάζω · Subjunctive: continuous form (να) · passive · εμείς` | `Με την αδερφή μου προσπαθούμε **να δοκιμαζόμαστε** σε μεγάλους αγώνες.` | `My sister and I try to test ourselves in big competitions.` | `Мы с сестрой стараемся испытывать себя на больших соревнованиях.` | `to try (in general); to taste (food)` | `to try one's hand at, to test oneself` | `δοκιμάζομαι with a person subject (be tested, suffer) is literary; no everyday sentence` |
| 10 | 2000023508 | `δοκιμάζω · Subjunctive: continuous form (να) · passive · εγώ` | `Μου αρέσει **να δοκιμάζομαι** σε κάτι διαφορετικό κάθε χρόνο.` | `I like to try my hand at something different every year.` | `Мне нравится каждый год пробовать себя в чём-то другом.` | `to try (in general); to taste (food)` | `to try one's hand at, to test oneself` | `δοκιμάζομαι with a person subject (be tested, suffer) is literary; no everyday sentence` |
| 11 | 2000023523 | `επιστρέφω · Subjunctive: continuous form (να) · passive · αυτός` | `Κάθε ποδήλατο πρέπει **να επιστρέφεται** ως τις οχτώ το βράδυ.` | `Every bike must be returned by eight in the evening.` | `Каждый велосипед нужно возвращать до восьми вечера.` | `to come back` | `to be returned (given back)` | `επιστρέφεται is only "is refunded, given back", not the list's "come back"` |
| 12 | 2000023534 | `λογαριάζω · Subjunctive: continuous form (να) · passive · αυτοί` | `Ο καθηγητής είπε **να μη λογαριάζονται** τα πρώτα διαγωνίσματα.` | `The teacher said that the first tests should not count.` | `Учитель сказал, чтобы первые контрольные не засчитывались.` | `to calculate` | `to count, to be taken into account` | `passive αυτοί of λογαριάζω after να: only the "count, be valid" sense, not calculate` |
| 13 | 2000023544 | `μυρίζω · Subjunctive: continuous form (να) · passive · εσύ` | `Στη δουλειά μας πρέπει **να μυρίζεσαι** τα προβλήματα πριν έρθουν.` | `In our job you have to sense problems before they come.` | `В нашей работе ты должен чуять проблемы до того, как они придут.` | `to smell` | `to sense, get wind of` | `μυρίζομαι is "get wind of, suspect" (μυρίστηκα κάτι), outside the list's "smell"; perceiving a smell is μυρίζω (να μυρίζεις)` |
| 14 | 2000023546 | `ολοκληρώνω · Present · passive · εγώ` | `Με τη μουσική **ολοκληρώνομαι** ως άνθρωπος.` | `Through music I find fulfilment as a person.` | `В музыке я реализуюсь как человек.` | `to complete, to finish` | `to feel fulfilled, fulfil oneself` | `a person as subject of ολοκληρώνομαι exists only as psychology jargon "feel fulfilled", not the list sense "complete, finish"` |
| 15 | 2000023551 | `πίνω · Present · passive · εσύ` | `Όταν πεινάς, δεν **πίνεσαι** με τίποτα!` | `When you're hungry, you're completely unbearable!` | `Когда ты голодный, ты просто невыносим!` | `to drink` | `to be unbearable (in the negative, colloquial)` | `2sg passive πίνεσαι lives only in slang δεν πίνεσαι "you are unbearable", not the "drink" sense` |
| 16 | 2000023608 | `σκίζω · Subjunctive: continuous form (να) · passive · εμείς` | `Πρέπει **να σκιζόμαστε** για να κρατήσουμε το μαγαζί ανοιχτό.` | `We have to work flat out to keep the shop open.` | `Нам нужно вкалывать, чтобы магазин оставался открытым.` | `to tear` | `to go all out, to work flat out` | `with a person σκίζομαι is slang "go all out" (σκιζόμαστε για την ομάδα), outside the list's "tear"` |
| 17 | 2000023631 | `τρώω · Subjunctive: continuous form (να) · passive · εγώ` | `Δεν μου αρέσει **να τρώγομαι** με τους γείτονες.` | `I don't like squabbling with the neighbours.` | `Я не люблю ругаться с соседями.` | `to eat` | `to bicker, to squabble` | `passive τρώγομαι in the eat sense has no use for εγώ` |
| 18 | 2000023632 | `τρώω · Subjunctive: continuous form (να) · passive · εσύ` | `Γιατί πρέπει **να τρώγεσαι** συνέχεια με τη μαμά σου;` | `Why do you have to keep squabbling with your mum?` | `Зачем тебе всё время ссориться с мамой?` | `to eat` | `to bicker, to squabble` | `passive τρώγομαι in the eat sense has no use for εσύ` |
| 19 | 2000023636 | `φέρνω · Present · passive · εσύ` | `Μου **φέρνεσαι** σαν να είμαι μικρό παιδί!` | `You treat me as if I were a little child!` | `Ты обращаешься со мной как с маленьким ребёнком!` | `to bring` | `to behave, to treat (someone)` | `φέρνεσαι means only 'you behave' (colloquial for φέρεσαι), not the list sense 'bring'` |
| 20 | 2000023655 | `χαρίζω · Subjunctive: continuous form (να) · passive · εσείς` | `Δεν πρέπει **να χαρίζεστε** στον Νίκο επειδή είναι μικρός.` | `You shouldn't go easy on Nikos because he's little.` | `Вам не стоит делать Никосу поблажки из-за того, что он маленький.` | `to donate, to gift` | `to go easy on someone` | `χαρίζομαι with a person means "go easy on someone", another sense; no use in the list sense` |

### Kept skips (10 of 419)

`random.Random(int(sha256, 16)).sample(cells, 10)` drew them from the kept skips' cells in order, with the sha256 above. They are in cell order.

| # | Cell | Gloss | Old reason | New reason |
|---|---|---|---|---|
| 1 | `γυρίζω · Future: continuous form · passive · εσύ` | `to come back` | `γυρίζομαι has no use in the list sense 'come back' (the active γυρίζω is intransitive there); γυρίζεται means 'is filmed' or 'is turned'` | `no personal passive: 'come back' is the active (θα γυρίζεις), and γυρίζεται 'is filmed' takes a film or a scene, never a person` |
| 2 | `γυρίζω · Present · passive · εσείς` | `to come back` | `γυρίζεστε has no use in the sense "come back"` | `no personal passive: 'come back' is the active (γυρίζετε), and γυρίζεται 'is filmed' takes a film or a scene, never a person` |
| 3 | `εννοώ · Present · passive · εσύ` | `to mean` | `no real use: a person is not "meant"; the passive lives only in εννοείται "it goes without saying"` | `no personal passive in any sense: Greek says the active (εσένα εννοεί), and the passive lives only in the impersonal εννοείται (it goes without saying)` |
| 4 | `επιστρέφω · Future: continuous form · passive · εμείς` | `to come back` | `the passive exists only in the "give back, refund" sense, not the list's "come back"; no person subject` | `no person subject in either sense: for come back Greek says the active θα επιστρέφουμε, and for a refund the money is the subject (θα μας επιστρέφονται τα χρήματα)` |
| 5 | `επιστρέφω · Future: continuous form · passive · εγώ` | `to come back` | `the passive exists only in the "give back, refund" sense, not the list's "come back"; no person subject` | `no person subject in either sense: for come back Greek says the active θα επιστρέφω, and for a refund the money is the subject (θα μου επιστρέφονται τα χρήματα)` |
| 6 | `παραδίδω · Future: continuous form · passive · εσείς` | `to deliver` | `παραδίδεστε of people means "surrender", another sense; no "deliver" use` | `παραδίδομαι 'give in, give up' is one act: Greek says θα παραδοθείτε (simple); a lasting attitude takes the present or να (δεν παραδίδεστε εύκολα)` |
| 7 | `συνηθίζω · Future: continuous form · passive · εμείς` | `to get used to, to get accustomed to` | `no personal passive; only impersonal συνηθίζεται "it is customary"` | `no personal passive in either sense: Greek says the active (θα συνηθίσουμε); the passive lives only in the impersonal συνηθίζεται "it is customary" and όλα συνηθίζονται "one gets used to everything"` |
| 8 | `τσιμπάω · Subjunctive: continuous form (να) · passive · εγώ` | `to pinch` | `τσιμπιέμαι is slang; no passive of "pinch" in use` | `being pinched is said with the active (να με τσιμπάνε), the reciprocal "pinch each other" needs a plural (να τσιμπιούνται), and τσιμπιέμαι is slang "get a crush"` |
| 9 | `φοράω · Future: continuous form · passive · εγώ` | `to wear` | `φοριέμαι ("be in fashion") has no personal use` | `φοριέμαι has no personal use: "is worn, is in fashion" is said only of clothes (φοριέται, φοριούνται); of a person in fashion Greek says θα είμαι μέσα στη μόδα` |
| 10 | `φωτίζω · Subjunctive: continuous form (να) · passive · εσείς` | `to light, to illuminate, to light up` | `φωτίζομαι with a person means "be enlightened"; no neutral use for εσείς` | `φωτίζομαι with a person means 'be enlightened' (religious or learned), not an everyday sense; light on people is said with the active (να σας φωτίζει ο ήλιος)` |

### Verbs of the new rows (48)

The reviewer reads every line. A verb with two senses lists both.

| Lemma | Gloss | Chosen sense | New rows |
|---|---|---|---|
| `αγοράζω` | `to buy` | `to be bought off, won over` | 1 |
| `αγριεύω` | `to roughen, to become wild, to make angry` | `to get frightened` | 18 |
| `ανταποκρίνομαι` | `to respond` | `to correspond to, match` | 1 |
| `αντιμετωπίζω` | `to confront, to face, to encounter, to cope with` | `to be treated (as)` | 11 |
| `ασκώ` | `to use` | `to exercise, train` | 10 |
| `ασφαλίζω` | `to secure` | `to get insured` | 15 |
| `αφήνω` | `to leave, to let` | `to put oneself in someone's hands` | 1 |
| `αφαιρώ` | `to subtract` | `to get distracted` | 10 |
| `γίνομαι` | `to become` | `to take place` | 1 |
| `γελάω` | `to laugh` | `to be mistaken; to fool oneself; to be fooled` | 9 |
| `γυρίζω` | `to come back` | `to be filmed` | 6 |
| `δίνω` | `to give` | `to devote oneself` | 1 |
| `διαλύω` | `to dissolve` | `to fall apart (of a person); to break up (of a group)` | 8 |
| `διατηρούμαι` | `to be maintained, to be preserved` | `to keep well (of a person)` | 9 |
| `διαφημίζω` | `to advertise` | `to advertise (one's business)` | 2 |
| `δοκιμάζω` | `to try (in general); to taste (food)` | `to try one's hand at, to test oneself` | 9 |
| `δουλεύω` | `to work` | `to be worked (of a material)` | 1 |
| `εκδηλώνομαι` | `to be expressed` | `to show one's feelings (to someone)` | 4 |
| `ενεργώ` | `to act, to do` | `to be carried out` | 4 |
| `επιστρέφω` | `to come back` | `to be returned (given back); to be refunded` | 4 |
| `καταστρέφομαι` | `to be destroyed` | `to ruin oneself (health); to be ruined (financially)` | 4 |
| `κολλάω` | `to stick` | `to be caught, to be passed on (an illness)` | 2 |
| `λογαριάζω` | `to calculate` | `to count, to be taken into account` | 6 |
| `μετράω` | `to count` | `to be counted (on one's fingers: to be very few)` | 2 |
| `μυρίζω` | `to smell` | `to sense, get wind of` | 7 |
| `ολοκληρώνω` | `to complete, to finish` | `to feel fulfilled, fulfil oneself` | 6 |
| `πίνω` | `to drink` | `to be unbearable (in the negative, colloquial)` | 1 |
| `παίρνω` | `to take` | `to get down, lose heart (with από κάτω)` | 10 |
| `παραδίδω` | `to deliver` | `to give in, give up` | 7 |
| `πετιέμαι` | `to pop out` | `to jump up (from sleep)` | 1 |
| `πιάνω` | `to touch` | `to hold on (to)` | 2 |
| `πουλάω` | `to sell` | `to sell oneself, to be for sale (of a person)` | 1 |
| `προβάλλω` | `to play, to show` | `to promote oneself, to be promoted` | 2 |
| `προβλέπω` | `to foresee, to expect` | `to be provided for (by rules)` | 4 |
| `προσέχω` | `to pay attention to` | `to take care of oneself; to take care of oneself, to watch one's diet` | 8 |
| `ρίχνω` | `to throw` | `to throw oneself, to jump (into the water); to throw oneself, to flop (onto a sofa); to throw oneself into (work)` | 13 |
| `σκίζω` | `to tear` | `to go all out, to work flat out; to go all out, to bend over backwards; to go all out, to give one's all` | 12 |
| `στολίζω` | `to decorate` | `to dress up` | 1 |
| `στρώνω` | `to lay, to set, to make` | `to sprawl, to make oneself comfortable; to settle down to (study, work); to settle down (at the table)` | 8 |
| `τονίζω` | `to put accent on` | `to be emphasised` | 2 |
| `τοποθετώ` | `to place, to locate` | `to take a stand (on an issue)` | 1 |
| `τρώω` | `to eat` | `to bicker, to squabble` | 9 |
| `φέρνω` | `to bring` | `to behave, to treat (someone)` | 4 |
| `φτιάχνω` | `to make` | `to do oneself up, get ready to go out` | 6 |
| `φυτεύω` | `to plant` | `to plant oneself somewhere and stay put` | 3 |
| `χαλάω` | `to break, to break down` | `to get upset` | 1 |
| `χαρίζω` | `to donate, to gift` | `to go easy on someone` | 10 |
| `ψάχνω` | `to search, to look for` | `to look around (for something), explore one's options` | 11 |
