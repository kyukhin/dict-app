# Drill examples: a sample for review

Written by `Scripts/drill_examples.py --sample` ([0134-example-sentences.md](../../docs/specs/0134-example-sentences.md), "Checks", 3). Do not edit by hand.

kyukhin reads the Greek, the English and the Russian. A wrong form or a wrong meaning: its cause is fixed, the rows it touched are generated again and a new sample is drawn. A Wiktionary row's Greek and English are Wiktionary's; its Russian is generated.

## The round's verdicts against `4009d43`

The review round's counts against its base, beside the first sample's prediction (0134, "How the data was made", 5). A count far outside the prediction means the round is looked at again before the sample is read.

- Corpus rows gone back: 819 of 2,659 (30.8%); prediction 10% to 18%. Fixed (translations): 38 of 2,659 (1.4%)
- Re-read rows changed or skipped: 469 of 1,537 (30.5%); prediction 20% to 30%. Rewritten (the Greek): 329; only the translations: 55; skipped: 85
- The first sample's point fixes among them ("Claude's read in a separate session" in `model` or `checked_by`): corpus rows fixed 4; re-read rows rewritten 6, with their translations fixed 1, skipped 1. Its corpus rows gone back are among the corpus rows gone back

## Corpus rows (#385)

20 of the 1,840 rows of `Scripts/data/drill-examples/ell-corpus.tsv`, drawn by risk (0134, "How the data was made", 5): each group by one `random.Random(int(sha256, 16))` with the file's sha256 `34c419cc784f7e0945b88fe973e6c69b7e155c0594c580f331b4ed253d2137ef`, from the rows the groups before it did not take; in id order. "Original" is the document's text where LibreDict changed punctuation, capitals, a look-alike letter or a speaker tag (the byline then says "adapted").

- Transcripts: the two CLARIN:EL conversation corpora (Babiniotis archive, Corpus of written transcripts of everyday conversations of the Department of Linguistics)
- Old literature: the public-domain works (Πηνελόπη Δέλτα, «Για την πατρίδα»; Πηνελόπη Δέλτα, «Η ζωή του Χριστού»; Πηνελόπη Δέλτα, «Η καρδιά της βασιλοπούλας»; Πηνελόπη Δέλτα, «Παραμύθι χωρίς όνομα»; Πηνελόπη Δέλτα, «Τρελαντώνης»)
- Five words or fewer: any source

### Transcripts (8)

| # | id | Cell | Greek | Original | English | Russian | Byline |
|---|---|---|---|---|---|---|---|
| 1 | 3000000007 | αγαπάω · Subjunctive: simple form (να) · αυτοί | Και καλό είναι να προσπαθήσουν **να αγαπήσουν** το διάβασμα. | Και καλό είναι να προσπαθήσουν να αγαπήσουν το διάβασμα | And it is good for them to try to love reading. | И хорошо бы им постараться полюбить чтение. | Babiniotis archive · CLARIN:EL · CC BY-NC 4.0 · adapted · translation: LibreDict, generated |
| 2 | 3000000172 | αναφέρομαι · Present · passive · εσείς | Αυτή είναι η δήλωση, σε αυτήν **αναφέρεστε**; | αυτή είναι η δήλωση σε αυτήν αναφέρεστε; | This is the statement: is it the one you are referring to? | Вот это заявление — вы о нём говорите? | Babiniotis archive · CLARIN:EL · CC BY-NC 4.0 · adapted · translation: LibreDict, generated |
| 3 | 3000000429 | βασίζομαι · Subjunctive: simple form (να) · passive · εσύ | Ναι, αλλά αυτός είναι φίλος σου. Μπορείς **να βασιστείς** πάνω του. | Ναι αλλά αυτός είναι φίλος σου Μπορείς να βασιστείς πάνω του | Yes, but he's your friend. You can rely on him. | Да, но он же твой друг. Ты можешь на него положиться. | Babiniotis archive · CLARIN:EL · CC BY-NC 4.0 · adapted · translation: LibreDict, generated |
| 4 | 3000000870 | επισκέπτομαι · Aorist (simple past) · passive · εσύ | Εσύ πήγες στο σπίτι του και τον **επισκέφτηκες**; | (the same) | Did you go to his house and visit him? | Ты сходил к нему домой и навестил его? | Babiniotis archive · CLARIN:EL · CC BY-NC 4.0 · translation: LibreDict, generated |
| 5 | 3000001209 | κλειδώνω · Present · εσείς | Λοιπόν, στη Ρόδο **κλειδώνετε** την πόρτα; | Λοιπόν στη Ρόδο κλειδώνετε την πόρτα; | So, do you lock the door in Rhodes? | Ну а на Родосе вы запираете дверь? | Babiniotis archive · CLARIN:EL · CC BY-NC 4.0 · adapted · translation: LibreDict, generated |
| 6 | 3000001921 | προσέχω · Aorist (simple past) · εσείς | Τα συνθήματα στους τοίχους τα **προσέξατε**; | (the same) | Did you notice the slogans on the walls? | Вы заметили лозунги на стенах? | Babiniotis archive · CLARIN:EL · CC BY-NC 4.0 · translation: LibreDict, generated |
| 7 | 3000002461 | φοράω · Aorist (simple past) · εσύ | Μετά **φόρεσες** τη μάσκα; | μετά φόρεσες τη μάσκα; | Did you put on the mask after that? | А потом ты надел маску? | Babiniotis archive · CLARIN:EL · CC BY-NC 4.0 · adapted · translation: LibreDict, generated |
| 8 | 3000002536 | χαλαρώνω · Present · εσύ | Το βράδυ, πριν σε πάρει ο ύπνος, **χαλαρώνεις** όταν διαβάζεις ένα βιβλίο. | Το βράδυ πριν σε πάρει ο ύπνος χαλαρώνεις όταν διαβάζεις ένα βιβλίο | In the evening, before you fall asleep, you relax when you read a book. | Вечером, перед тем как заснуть, ты расслабляешься, когда читаешь книгу. | Babiniotis archive · CLARIN:EL · CC BY-NC 4.0 · adapted · translation: LibreDict, generated |

### Old literature (6)

| # | id | Cell | Greek | Original | English | Russian | Byline |
|---|---|---|---|---|---|---|---|
| 1 | 3000000810 | εξακολουθώ · Aorist (simple past) · αυτός | Με το παιδί στην αγκαλιά **εξακολούθησε** το δρόμο της. | (the same) | With the child in her arms, she continued on her way. | С ребёнком на руках она продолжила свой путь. | Πηνελόπη Δέλτα, «Η καρδιά της βασιλοπούλας» · openbook.gr · public domain · translation: LibreDict, generated |
| 2 | 3000000828 | εξηγώ · Imperfect · αυτοί | Όλα μαζί τ' αδέλφια γελούσαν, ρωτούσαν, **εξηγούσαν**, τόσο που δεν άκουσαν τα βήματα στη σκάλα. | (the same) | All the brothers and sisters were laughing, asking and explaining together, so much that they did not hear the steps on the stairs. | Все братья и сёстры вместе смеялись, спрашивали, объясняли, да так, что не услышали шагов на лестнице. | Πηνελόπη Δέλτα, «Τρελαντώνης» · openbook.gr · public domain · translation: LibreDict, generated |
| 3 | 3000000843 | επαναλαμβάνω · Subjunctive: simple form (να) · εσύ | Μην ξεχάσεις **να του επαναλάβεις** τα λόγια που σου είπα. | (the same) | Don't forget to repeat to him the words I told you. | Не забудь повторить ему слова, которые я тебе сказал. | Πηνελόπη Δέλτα, «Παραμύθι χωρίς όνομα» · openbook.gr · public domain · translation: LibreDict, generated |
| 4 | 3000000945 | ζεσταίνω · Subjunctive: simple form (να) · εσύ | Σήκω **να ζεστάνεις** λίγο γάλα και να φέρεις μερικά παξιμάδια. | (the same) | Get up and warm some milk and bring a few rusks. | Вставай, подогрей немного молока и принеси несколько сухарей. | Πηνελόπη Δέλτα, «Παραμύθι χωρίς όνομα» · openbook.gr · public domain · translation: LibreDict, generated |
| 5 | 3000000971 | θέλω · Aorist (simple past) · εσύ | Γιατί **θέλησες** να φύγεις; | (the same) | Why did you want to leave? | Почему ты захотел уйти? | Πηνελόπη Δέλτα, «Παραμύθι χωρίς όνομα» · openbook.gr · public domain · translation: LibreDict, generated |
| 6 | 3000001715 | παρουσιάζομαι · Subjunctive: simple form (να) · passive · εσύ | Είναι ανάγκη **να παρουσιαστείς** αυτή τη στιγμή. | (the same) | You need to present yourself right now. | Тебе нужно явиться прямо сейчас. | Πηνελόπη Δέλτα, «Παραμύθι χωρίς όνομα» · openbook.gr · public domain · translation: LibreDict, generated |

### Five words or fewer (6)

| # | id | Cell | Greek | Original | English | Russian | Byline |
|---|---|---|---|---|---|---|---|
| 1 | 3000000184 | ανεβαίνω · Aorist (simple past) · εμείς | Όχι, στο τραπέζι δεν **ανεβήκαμε**. | Όχι στο τραπέζι δεν ανεβήκαμε | No, we didn't climb onto the table. | Нет, на стол мы не залезли. | Babiniotis archive · CLARIN:EL · CC BY-NC 4.0 · adapted · translation: LibreDict, generated |
| 2 | 3000000863 | επιλέγω · Imperative: simple form · εσείς | **Επιλέξτε** το σωστό. | (the same) | Choose the correct one. | Выберите правильный вариант. | CGL Modern Greek Texts Corpora: corpus of Educational Textbooks · CLARIN:EL · CC BY-NC-SA 4.0 · translation: LibreDict, generated |
| 3 | 3000001091 | καπνίζω · Present · αυτοί | Γιατί οι μαθητές **καπνίζουν**; | (the same) | Why do students smoke? | Почему школьники курят? | CGL Modern Greek Texts Corpora: corpus of Educational Textbooks · CLARIN:EL · CC BY-NC-SA 4.0 · translation: LibreDict, generated |
| 4 | 3000001421 | μετακομίζω · Subjunctive: simple form (να) · εγώ | Εντάξει, τώρα **να μετακομίσω**; | Εντάξει τώρα να μετακομίσω; | OK, should I move now? | Ладно, мне теперь переехать? | Babiniotis archive · CLARIN:EL · CC BY-NC 4.0 · adapted · translation: LibreDict, generated |
| 5 | 3000001661 | παγώνω · Subjunctive: continuous form (να) · αυτοί | Τα νερά άρχισαν **να παγώνουν**. | (the same) | The waters began to freeze. | Воды начали замерзать. | Πηνελόπη Δέλτα, «Στα μυστικά του βάλτου» · openbook.gr · CC BY-SA 4.0 · translation: LibreDict, generated |
| 6 | 3000001778 | περπατάω · Present · εσύ | Πρόσεχε τουλάχιστον πώς **περπατάς**! | (the same) | At least watch how you walk! | Хотя бы смотри, как ты ходишь! | Pedagogical Greek L2 textbooks corpus · CLARIN:EL · CC BY-NC-SA 4.0 · translation: LibreDict, generated |

## Rows of `ell.tsv`

30 of the 1,452 rows of `Scripts/data/drill-examples/ell.tsv` that `9473f5e`'s file does not hold, the rows the ticket adds (wiktionary 0, generated 1,452), drawn by risk against `4009d43` (0134, "How the data was made", 5): rows whose texts did not change are left ok, rows whose texts changed, other than the first sample's reviewer's (`model`), are rewritten; each group by one `random.Random(int(sha256, 16))` with the file's sha256 `f50fd3092fa1b9184665d92abf0fe40c19df992330643c4a85c553472a45370c`, so nobody picks them; in id order within a group.

### Left ok (20)

| # | id | Source | Cell | Greek | English | Russian | Skip it replaces |
|---|---|---|---|---|---|---|---|
| 1 | 2000021827 | generated | αδυνατίζω · Subjunctive: continuous form (να) · αυτοί | Είναι φυσικό οι γάτες **να αδυνατίζουν** το καλοκαίρι. | It's normal for cats to get thinner in summer. | Это нормально, что летом кошки худеют. | change of state; no natural continuous να (B10) |
| 2 | 2000021880 | generated | ανακυκλώνω · Future: continuous form · εσύ | Στη νέα σου γειτονιά **θα ανακυκλώνεις** πιο εύκολα. | In your new neighbourhood you'll recycle more easily. | В новом районе тебе будет проще сдавать мусор на переработку. | no natural εσύ frame; the same "from now on" crutch as the other persons (B11) |
| 3 | 2000021885 | generated | ανανεώνω · Subjunctive: continuous form (να) · passive · εσύ | Πρέπει **να ανανεώνεσαι** κάθε τόσο, αλλιώς θα κουραστείς. | You need to recharge every so often, or you'll wear yourself out. | Тебе нужно время от времени набираться сил, иначе ты устанешь. | ανανεώνομαι of a person has no natural να + present use |
| 4 | 2000022012 | generated | αποκτώ · Subjunctive: continuous form (να) · εμείς | Δεν χρειάζεται **να αποκτούμε** όλο και περισσότερα πράγματα. | We don't need to keep acquiring more and more things. | Нам не нужно приобретать всё больше и больше вещей. | no natural εμείς frame; stilted |
| 5 | 2000022034 | generated | απορώ · Subjunctive: continuous form (να) · αυτοί | Βλέπω τους τουρίστες **να απορούν** με τα ωράρια των μαγαζιών. | I see the tourists puzzled by the shops' opening hours. | Я вижу, как туристы удивляются часам работы магазинов. | a third-plural continuous να of απορώ reads stilted; no natural frame |
| 6 | 2000022246 | generated | διηγούμαι · Subjunctive: continuous form (να) · passive · εσείς | Σας αρέσει **να διηγείστε** ιστορίες στα παιδιά σας; | Do you like telling stories to your children? | Вам нравится рассказывать истории своим детям? | no natural 2pl continuous να; stilted |
| 7 | 2000022254 | generated | δροσίζω · Future: continuous form · εγώ | Στη ζέστη **θα δροσίζω** τον παππού με μια βρεγμένη πετσέτα. | In the heat I'll be cooling Grandpa with a wet towel. | В жару я буду освежать дедушку мокрым полотенцем. | no natural ongoing future for εγώ cooling something |
| 8 | 2000022278 | generated | εκφράζομαι · Future: continuous form · passive · εγώ | Από τώρα **θα εκφράζομαι** πιο προσεκτικά μπροστά στα παιδιά. | From now on I'll express myself more carefully in front of the children. | Теперь я буду выражаться осторожнее при детях. | the same "in time I will express myself" frame as the kept 2sg and the understanding rows; stilted for 1sg here |
| 9 | 2000022303 | generated | ελευθερώνω · Subjunctive: continuous form (να) · εσείς | Παρακαλούμε **να ελευθερώνετε** τις θέσεις μόλις τελειώσετε το φαγητό. | Please free up the seats as soon as you finish eating. | Просим освобождать места, как только вы закончите есть. | no natural frame in this person beyond the rows kept; stilted |
| 10 | 2000022441 | generated | καίω · Subjunctive: continuous form (να) · passive · εσύ | Τρώγε τη σούπα πιο αργά για **να μην καίγεσαι**. | Eat your soup more slowly so you don't burn yourself. | Ешь суп помедленнее, чтобы не обжигаться. | καίγομαι 'get burnt' is one event; no natural να use here |
| 11 | 2000022613 | generated | νομίζω · Subjunctive: continuous form (να) · εμείς | Δεν είναι σωστό **να νομίζουμε** ότι τα ξέρουμε όλα. | It isn't right for us to think we know everything. | Неправильно думать, что мы всё знаем. | no natural frame in this person beyond those used; stilted |
| 12 | 2000022633 | generated | ξεφλουδίζω · Subjunctive: continuous form (να) · passive · αυτός | Το αγγούρι δεν χρειάζεται **να ξεφλουδίζεται** για τη σαλάτα. | The cucumber doesn't need to be peeled for the salad. | Огурец не нужно чистить для салата. | only the recipe present (ξεφλουδίζεται) is natural; a να passive is stilted, skip generously |
| 13 | 2000022643 | generated | ξημερώνω · Future: continuous form · passive · εσείς | Στις διακοπές **θα ξημερώνεστε** πάλι έξω; | On holiday will you be staying out till dawn again? | В отпуске вы опять будете гулять до рассвета? | ξημερώνομαι 'stay up till dawn' has no natural continuous future; stilted |
| 14 | 2000022701 | generated | παρακολουθώ · Future: continuous form · passive · εσείς | **Θα παρακολουθείστε** από τον γιατρό σας κάθε τρεις μήνες. | You will be monitored by your doctor every three months. | Вас будет наблюдать ваш врач каждые три месяца. | παρακολουθούμαι for a person means 'be under surveillance'; no natural everyday continuous future |
| 15 | 2000022709 | generated | παρουσιάζομαι · Future: continuous form · passive · εγώ | Από τη Δευτέρα **θα παρουσιάζομαι** στη δουλειά στις οχτώ. | From Monday I'll be reporting for work at eight. | С понедельника я буду являться на работу в восемь. | no natural 1sg continuous future of παρουσιάζομαι (B7) |
| 16 | 2000022746 | generated | περιγράφω · Subjunctive: continuous form (να) · αυτοί | Μου αρέσει να ακούω τους παππούδες **να περιγράφουν** τα παλιά. | I like listening to the grandparents describe the old days. | Мне нравится слушать, как дедушки и бабушки описывают былые времена. | no natural continuous να with αυτοί beyond the rows kept; would be stilted |
| 17 | 2000022976 | generated | σπάζω · Future: continuous form · εσύ | Με την μπάλα στο σαλόνι, **θα σπάζεις** συνέχεια κάτι. | With the ball in the living room, you will keep breaking something. | С мячом в гостиной ты постоянно будешь что-нибудь разбивать. | a 2sg continuous future of σπάζω only fits a forced warning ("you'll keep breaking plates"); the 3sg and 3pl carry the frame |
| 18 | 2000022991 | generated | σπρώχνω · Subjunctive: continuous form (να) · passive · αυτός | Ο Κώστας δεν σταματάει **να σπρώχνεται** με τον διπλανό του. | Kostas doesn't stop pushing and shoving with the boy next to him. | Костас не перестаёт толкаться с соседом. | σπρώχνομαι 'jostle' needs a crowd as subject; no natural 3sg use |
| 19 | 2000023155 | generated | τρίβω · Future: continuous form · εσείς | **Θα τρίβετε** τα πόδια με αυτή την κρέμα κάθε βράδυ. | You will rub your legs with this cream every evening. | Вы будете натирать ноги этим кремом каждый вечер. | no natural continuous future of "rub" with εσείς; would be stilted |
| 20 | 2000023158 | generated | τρίβω · Future: continuous form · αυτός | Από αύριο ο Νίκος **θα τρίβει** τις κατσαρόλες στην ταβέρνα. | From tomorrow Nikos will be scrubbing the pots at the taverna. | С завтрашнего дня Никос будет драить кастрюли в таверне. | no natural continuous future of "rub" with a third-person singular subject; would be stilted |

### Rewritten (10)

| # | id | Source | Cell | Greek | English | Russian | Skip it replaces |
|---|---|---|---|---|---|---|---|
| 21 | 2000022021 | generated | απομονώνω · Future: continuous form · εσείς | Στο εργαστήριο **θα απομονώνετε** κάθε δείγμα σε ξεχωριστό κουτί. | In the lab you'll be isolating each sample in a separate box. | В лаборатории вы будете изолировать каждый образец в отдельной коробке. | continuous future of this learned verb only in a stilted frame (B7) |
| 22 | 2000022292 | generated | ελευθερώνω · Future: continuous form · εμείς | Μετά από κάθε μάθημα **θα ελευθερώνουμε** αμέσως την αίθουσα. | After every lesson we'll be vacating the classroom straight away. | После каждого урока мы будем сразу освобождать класс. | continuous future of setting free in this person only in a stilted frame (B7) |
| 23 | 2000022309 | generated | ελευθερώνω · Subjunctive: continuous form (να) · passive · αυτός | Το δωμάτιο πρέπει **να ελευθερώνεται** ως τις έντεκα. | The room must be vacated by eleven. | Номер нужно освобождать до одиннадцати. | ελευθερώνομαι in the continuous only in a stilted frame; a freed seat or animal reads better with the simple or the active |
| 24 | 2000022642 | generated | ξημερώνω · Future: continuous form · passive · εγώ | Τον Δεκέμβριο, με τις γιορτές, **θα ξημερώνομαι** στη δουλειά. | In December, with the holidays, I'll be at work till dawn. | В декабре из-за праздников я буду засиживаться на работе до рассвета. | ξημερώνομαι 'stay up till dawn' has no natural continuous future; stilted |
| 25 | 2000022934 | generated | σκίζω · Future: continuous form · εσείς | Στο θέατρο **θα σκίζετε** τα εισιτήρια στην είσοδο. | At the theatre you'll be tearing the tickets at the entrance. | В театре вы будете надрывать билеты на входе. | tearing again and again in the future has no natural frame; stilted (B7) |
| 26 | 2000022951 | generated | σκεπάζω · Subjunctive: continuous form (να) · εσείς | Κάθε βράδυ στην κατασκήνωση **να σκεπάζετε** τη φωτιά με χώμα. | Every evening at camp, cover the fire with earth. | Каждый вечер в лагере засыпайте костёр землёй. | να σκεπάζετε for εσείς: no natural frame that differs from 2sg |
| 27 | 2000022960 | generated | σκουπίζω · Future: continuous form · εσείς | Στο καινούργιο σπίτι **θα σκουπίζετε** εσείς τη σκάλα κάθε Σάββατο. | In the new house you'll be the ones sweeping the stairs every Saturday. | В новом доме лестницу каждую субботу будете подметать вы. | would repeat the chore-rota frame of the 1sg, 2sg and 3pl rows |
| 28 | 2000023144 | generated | τοποθετώ · Future: continuous form · passive · εμείς | Στη χορωδία **θα τοποθετούμαστε** κατά ύψος. | In the choir we'll be placed by height. | В хоре нас будут расставлять по росту. | passive εμείς of τοποθετώ in the continuous future: no natural frame |
| 29 | 2000023154 | generated | τρίβω · Future: continuous form · εμείς | Όλο το Σάββατο **θα τρίβουμε** τις πόρτες πριν τις βάψουμε. | We'll be sanding the doors all Saturday before we paint them. | Всю субботу мы будем шкурить двери, прежде чем их покрасить. | no natural continuous future of "rub" with εμείς; would be stilted |
| 30 | 2000023326 | generated | ψυχραίνω · Future: continuous form · passive · εσείς | Αν δεν μιλάτε, **θα ψυχραίνεστε** όλο και περισσότερο. | If you don't talk, you'll keep growing further apart. | Если не будете разговаривать, вы будете всё больше отдаляться друг от друга. | ψυχραίνομαι "fall out with" lives in the aorist (ψυχράθηκα); no natural continuous future |
