// ExerciseView.swift
// The runs (0131-learning.md, "Exercises" and "Instant feedback", #159):
// the run screen with its close button and progress bar, the three
// questions, the feedback bar and the summary. The views render the
// questions and states `ExerciseRunViewModel` gives them; the summary of a
// trainer, the session and mistakes practice (#161). Match the pairs
// (`MatchPairsView`, #160). The conjugation drill's run (0132, #168:
// `ConjugationRunView`) composes the same header, options, feedback bar and
// summary, and so does Dictation (0408, #443: `DictationRunView`).

import SwiftUI

/// A run, shown in a `fullScreenCover`. On iPad and in landscape the content
/// is at most 600 pt wide and centred.
struct ExerciseRunView: View {
    static let maxWidth: CGFloat = 600

    @StateObject private var vm: ExerciseRunViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    /// The screen's height: the bar's text scrolls past half of it (0408, #442).
    @State private var height: CGFloat = 0
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// QA #442: at accessibility sizes "Almost" is no bar above the keyboard but part of the
    /// scrolling content, under the field: a bar would hide the field on a small screen.
    private var almostInline: Bool { dynamicTypeSize.isAccessibilitySize }

    init(run: ExerciseRunViewModel.Run, lang: String, meaningsLang: String?) {
        _vm = StateObject(wrappedValue: ExerciseRunViewModel(run: run, lang: lang, meaningsLang: meaningsLang))
    }

    var body: some View {
        VStack(spacing: 0) {
            RunHeader(answered: vm.answered, position: vm.position, total: vm.total) {
                dismiss()
            }
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack {
                if let feedback = vm.feedback {
                    // 0134, #178: Example beside Continue when the word has examples.
                    // 0408, #442: the retype field, and no Continue before it is right.
                    // 0408, #432: a Sentences answer shows the full sentence, its translation and its byline.
                    FeedbackBar(feedback: feedback,
                                detail: vm.question?.example.map { AnyView(ExampleSentenceView(example: $0, number: 1)) },
                                detailMaxHeight: height / 2,
                                onExample: vm.sheetExamples.isEmpty ? nil : { vm.showExamples() },
                                retyped: vm.requiresRetype ? $vm.retyped : nil, retypeIsRight: vm.retypeIsRight,
                                retypeLanguage: vm.question?.word.key.lang,
                                showsContinue: vm.canContinue) {
                        Task { await vm.next() }
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                } else if let almost = vm.almost, !almostInline {
                    AlmostBar(line: almost, maxHeight: height / 2)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                } else if vm.synonym, !almostInline {
                    // #473: another word with the asked meaning: one more try, as after a slip.
                    AlmostBar(line: nil, maxHeight: height / 2)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(.easeOut(duration: 0.2), value: vm.feedback)
            .animation(.easeOut(duration: 0.2), value: vm.almost)
            .animation(.easeOut(duration: 0.2), value: vm.synonym)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
        .sheet(isPresented: $vm.showsExampleSheet) {
            if let content = vm.exampleSheet {
                ExampleSheet(content: content, showsContinue: vm.canContinue) {
                    Task { await vm.next() }
                }
            }
        }
        .background(Color(.systemBackground))
        .sensoryFeedback(trigger: vm.feedback) { _, feedback in
            feedback.flatMap { vm.haptic(for: $0.outcome) }
        }
        .sensoryFeedback(trigger: vm.almost) { _, almost in
            almost == nil ? nil : vm.slipHaptic()
        }
        .onChange(of: vm.feedback) { _, feedback in
            guard let feedback else { return }
            let lines = FeedbackBar.lines(feedback, locale: locale)
            AccessibilityNotification.Announcement([lines.title, lines.detail, lines.chosen].compactMap { $0 }
                .joined(separator: ". ")).post()
        }
        .onChange(of: vm.almost) { _, almost in
            guard let almost else { return }
            AccessibilityNotification.Announcement(AlmostBar.spoken(almost, locale: locale)).post()
        }
        // #473: "Another word with this meaning", with the slip's haptic.
        .sensoryFeedback(trigger: vm.synonym) { _, synonym in
            synonym ? vm.slipHaptic() : nil
        }
        .onChange(of: vm.synonym) { _, synonym in
            guard synonym else { return }
            AccessibilityNotification.Announcement(AlmostBar.spoken(nil, locale: locale)).post()
        }
        .task {
            await vm.start()
        }
        // #331: closing the run or leaving its screen stops the word.
        .onDisappear {
            vm.leave()
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("exercise_view")
    }

    @ViewBuilder
    private var content: some View {
        switch vm.phase {
        case .loading:
            ProgressView()
        case .question:
            if let question = vm.question {
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 24) {
                            questionView(question)
                            if let error = vm.errorMessage {
                                Text(error)
                                    .font(.footnote)
                                    .foregroundStyle(.red)
                            }
                        }
                        .padding()
                        .frame(maxWidth: Self.maxWidth, alignment: .leading)
                        .frame(maxWidth: .infinity)
                    }
                    .scrollDismissesKeyboard(.interactively)
                    // A new question starts at the top, with a fresh field.
                    .id(question)
                    // The typed line ends at the foot of the view, with the field above it.
                    .onChange(of: vm.almost) { _, almost in
                        guard almost != nil, almostInline else { return }
                        withAnimation { proxy.scrollTo(AlmostInline.typedLineID, anchor: .bottom) }
                    }
                    .onChange(of: vm.synonym) { _, synonym in
                        guard synonym, almostInline else { return }
                        withAnimation { proxy.scrollTo(AlmostInline.typedLineID, anchor: .bottom) }
                    }
                }
            } else {
                ProgressView()
            }
        case .empty:
            ContentUnavailableView {
                Label("exercise.nothing", systemImage: "checkmark.circle")
            } description: {
                if let error = vm.errorMessage {
                    Text(error)
                }
            }
        case .summary:
            RunSummaryView(summary: vm.summary ?? ReviewSummary(), goal: vm.goalProgress) {
                dismiss()
            }
            .frame(maxWidth: Self.maxWidth)
        }
    }

    @ViewBuilder
    private func questionView(_ question: Question) -> some View {
        if question.gap != nil, question.input == .choice {
            GapQuestionView(question: question, feedback: vm.feedback, answerHints: vm.answerHints) { option in
                Task { await vm.choose(option) }
            }
        } else if question.isRecognition {
            RecognitionQuestion(question: question, feedback: vm.feedback, answerHints: vm.answerHints,
                                spokenWord: vm.spokenWord) { option in
                Task { await vm.choose(option) }
            }
        } else if question.input == .choice {
            ProductionChoiceQuestion(question: question, feedback: vm.feedback, answerHints: vm.answerHints) { option in
                Task { await vm.choose(option) }
            }
        } else {
            ProductionTypedQuestion(question: question, feedback: vm.feedback,
                                    almost: almostInline ? vm.almost : nil, synonym: almostInline && vm.synonym,
                                    expected: vm.answerHints ? question.expected : nil, typed: $vm.typed,
                                    onCheck: { Task { await vm.check() } },
                                    onDontKnow: { Task { await vm.dontKnow() } })
        }
    }
}

/// A run's top bar: the close button and the progress bar, which VoiceOver
/// reads as "Question 4 of 15". At most 600 pt wide, centred.
struct RunHeader: View {
    let answered: Int
    /// The question shown, from 1.
    let position: Int
    let total: Int
    let onClose: () -> Void

    var body: some View {
        HStack(spacing: 16) {
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .frame(minWidth: 44, minHeight: 44)
            }
            .accessibilityLabel(Text("exercise.close"))
            .accessibilityIdentifier("exercise_close")

            ProgressView(value: Double(min(answered, max(total, 1))), total: Double(max(total, 1)))
                .accessibilityLabel(Text("exercise.progress \(position) \(total)"))
                .accessibilityValue(Text(verbatim: ""))
                .accessibilityIdentifier("exercise_progress")
        }
        .padding(.horizontal)
        .padding(.top, 8)
        .frame(maxWidth: ExerciseRunView.maxWidth)
    }
}

// MARK: - Questions

/// The word (large) with its endings, its part of speech, a speaker button
/// when the device has a voice (#202), and up to 4 meanings. The word's
/// accessibility value is what it spoke as it appeared (#331), none while
/// VoiceOver runs.
struct RecognitionQuestion: View {
    let question: Question
    let feedback: AnswerFeedback?
    let answerHints: Bool
    /// #331: the word spoken as the question appeared; empty for none.
    var spokenWord = ""
    let onChoose: (Int) -> Void
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver

    var body: some View {
        // #418: a forms line goes under the word, not inline at its size.
        let forms = GenderForms.isFormsLine(question.promptEndings, lang: question.promptLanguage)
            ? question.promptEndings : ""
        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading, spacing: 8) {
                NewWordBadge(isNew: question.isNew)
                HStack(alignment: .firstTextBaseline) {
                    LearnWordText(term: question.prompt, endings: forms.isEmpty ? question.promptEndings : "",
                                  lang: question.promptLanguage)
                        .font(.largeTitle.bold())
                        .fixedSize(horizontal: false, vertical: true)
                        // VoiceOver turned on mid-question would read the word twice.
                        .accessibilityValue(Text(verbatim: voiceOver ? "" : spokenWord))
                        .accessibilityIdentifier("exercise_prompt")
                    Spacer()
                    if let voice = SpeechService.voiceLanguages[question.word.key.lang], SpeechService.hasVoice(for: voice) {
                        Button {
                            SpeechService.shared.speak(question.word.term, language: voice)
                        } label: {
                            Image(systemName: "speaker.wave.2.fill")
                                .font(.title2)
                        }
                        .accessibilityLabel(Text("definition.a11y.speakWord"))
                    }
                }
                FormsLineText(forms: forms, lang: question.promptLanguage)
                    .accessibilityIdentifier("exercise_prompt_forms")
                if !question.word.partOfSpeech.isEmpty {
                    Text(PartOfSpeechText.shown(question.word.partOfSpeech))
                        .font(.subheadline)
                        .italic()
                        .foregroundStyle(.secondary)
                }
            }
            OptionList(question: question, feedback: feedback, answerHints: answerHints, onChoose: onChoose)
        }
    }
}

/// The meaning, and up to 4 words.
struct ProductionChoiceQuestion: View {
    let question: Question
    let feedback: AnswerFeedback?
    let answerHints: Bool
    let onChoose: (Int) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            MeaningPrompt(question: question)
            OptionList(question: question, feedback: feedback, answerHints: answerHints, onChoose: onChoose)
        }
    }
}

/// The Sentences question with options (0408, #432): "Fill the gap", the
/// sentence with its gap and its hint line, and up to 4 forms.
struct GapQuestionView: View {
    let question: Question
    let feedback: AnswerFeedback?
    let answerHints: Bool
    let onChoose: (Int) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            GapPrompt(question: question)
            OptionList(question: question, feedback: feedback, answerHints: answerHints, onChoose: onChoose)
        }
    }
}

/// "Fill the gap" over the sentence of a Sentences question, with its hint
/// line under it (`gap_title`, `gap_sentence`, `gap_hint`).
struct GapPrompt: View {
    let question: Question

    var body: some View {
        if let gap = question.gap {
            VStack(alignment: .leading, spacing: 8) {
                Text("exercise.gap.title")
                    .font(.headline)
                    .foregroundStyle(.secondary)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("gap_title")
                GapSentenceView(gap: gap, hint: question.hint)
            }
            .accessibilityElement(children: .contain)
        }
    }
}

/// The meaning, a text field ("Type the word in Greek"), Check and
/// "Don't know", which counts as wrong. A gap question (0408, #432) shows
/// its sentence instead of the meaning.
struct ProductionTypedQuestion: View {
    let question: Question
    let feedback: AnswerFeedback?
    /// 0408, #442: "Almost" under the field (accessibility sizes only).
    var almost: TypedDiff.Line?
    /// #473: "Another word with this meaning" under the field (accessibility sizes only).
    var synonym = false
    /// `-learningAnswerHints`: the right word, for UI tests.
    var expected: String?
    @Binding var typed: String
    let onCheck: () -> Void
    let onDontKnow: () -> Void
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            if question.gap != nil {
                GapPrompt(question: question)
            } else {
                MeaningPrompt(question: question)
            }
            TypedAnswerField(text: $typed, prompt: placeholder, feedback: feedback, almost: almost,
                             synonym: synonym, expected: expected, onCheck: onCheck, onDontKnow: onDontKnow)
        }
    }

    /// "Type the word in Greek"; without a language name for `und`. A gap
    /// question asks "Type the form" (0408).
    private var placeholder: Text {
        if question.gap != nil { return Text("exercise.typeForm") }
        let lang = question.word.key.lang
        guard lang != "und" else { return Text("exercise.typeWord") }
        return Text("exercise.typeIn \(LearnViewModel.languageNameInSentence(lang, locale: locale))")
    }
}

/// The typed answer's field with Check and "Don't know" (0131; 0408, #442, #408), shared by
/// Production and the conjugation drill. It takes the focus when it appears. After the answer it
/// stays, disabled, with the outcome's border, and Check and "Don't know" go.
struct TypedAnswerField: View {
    @Binding var text: String
    let prompt: Text
    let feedback: AnswerFeedback?
    /// "Almost" under the field (accessibility sizes only).
    var almost: TypedDiff.Line?
    /// #473: "Another word with this meaning" under the field (accessibility sizes only).
    var synonym = false
    /// `-learningAnswerHints`: the right answer as a hidden element `exercise_expected`.
    var expected: String?
    let onCheck: () -> Void
    let onDontKnow: () -> Void
    @FocusState private var isFocused: Bool

    private var isEmpty: Bool { text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            TextField(text: $text, prompt: prompt) {
                prompt
            }
            .font(.title3)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .submitLabel(.done)
            .focused($isFocused)
            .onSubmit {
                if !isEmpty { onCheck() }
            }
            .padding()
            .background(RoundedRectangle(cornerRadius: 12).strokeBorder(borderColor, lineWidth: 2))
            .disabled(feedback != nil)
            .accessibilityIdentifier("exercise_answer_field")

            if let almost {
                AlmostInline(line: almost)
            } else if synonym {
                AlmostInline(line: nil)
            }

            if feedback == nil {
                VStack(spacing: 12) {
                    Button(action: onCheck) {
                        Text("exercise.check")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .disabled(isEmpty)
                    .accessibilityIdentifier("exercise_check")

                    Button(action: onDontKnow) {
                        Text("exercise.dontKnow")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .accessibilityIdentifier("exercise_dont_know")
                }
            }
        }
        // No room of its own: the hidden element must not move the field.
        .overlay(alignment: .topLeading) {
            if let expected {
                Color.clear
                    .frame(width: 1, height: 1)
                    .accessibilityElement()
                    .accessibilityLabel(Text(verbatim: expected))
                    .accessibilityIdentifier("exercise_expected")
            }
        }
        .onAppear {
            isFocused = true
        }
    }

    private var borderColor: Color {
        switch feedback?.outcome {
        case .right?, .accent?: return .green
        case .wrong?: return .red
        case nil: return Color(.separator)
        }
    }
}

/// A production prompt: the meaning, as the dictionary or list gives it.
private struct MeaningPrompt: View {
    let question: Question

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            NewWordBadge(isNew: question.isNew)
            Text(AttributedString.learning(question.prompt, lang: question.promptLanguage))
                .font(.title2.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("exercise_prompt")
        }
    }
}

/// "New word" on a card's first question.
private struct NewWordBadge: View {
    let isNew: Bool

    var body: some View {
        if isNew {
            Text("exercise.newWord")
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .foregroundStyle(.white)
                .background(Capsule().fill(Color.accentColor))
                .accessibilityIdentifier("exercise_new_badge")
        }
    }
}

/// #418 (kyukhin, 2026-12-06): the forms line of a word shown large (the
/// Recognition prompt, the example sheet's header), on its own line under
/// the word, at body size, in the secondary colour, as the translation
/// under an example. Nothing for an empty line.
struct FormsLineText: View {
    let forms: String
    /// ISO 639-3; nil: the UI language's voice.
    var lang: String?

    var body: some View {
        if !forms.isEmpty {
            Text(AttributedString.learning(forms, lang: lang))
                .font(.body)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// A word as its list writes it: its endings in the secondary colour.
/// VoiceOver reads it in `lang`'s voice.
struct LearnWordText: View {
    let term: String
    let endings: String
    /// ISO 639-3; nil: the UI language's voice.
    var lang: String?

    var body: some View {
        if endings.isEmpty {
            Text(AttributedString.learning(term, lang: lang))
        } else {
            Text(AttributedString.learning(term, lang: lang))
                + Text(AttributedString.learning(" " + endings, lang: lang)).foregroundStyle(.secondary)
        }
    }
}

extension AttributedString {
    /// `text` tagged with its language (`languageIdentifier`, from ISO
    /// 639-3), so VoiceOver reads a meaning in the meanings language's
    /// voice, σπίτι in Greek in English via Greek (0131, "Meanings").
    static func learning(_ text: String, lang: String?) -> AttributedString {
        var run = AttributedString(text)
        if let lang, let identifier = SpeechService.voiceLanguages[lang] {
            run.languageIdentifier = identifier
        }
        return run
    }
}

// MARK: - Options and feedback

/// A question's options.
private struct OptionList: View {
    let question: Question
    let feedback: AnswerFeedback?
    let answerHints: Bool
    let onChoose: (Int) -> Void

    var body: some View {
        ChoiceOptions(options: question.options, lang: question.optionLanguage, rightIndex: question.rightIndex,
                      feedback: feedback, answerHints: answerHints, onChoose: onChoose)
    }
}

/// Up to 4 options as buttons, `exercise_option_<n>`. Once answered, the
/// right one turns green with a check mark, always, and a wrong choice red
/// with a cross: colour is never the only signal. E4's questions and E5's
/// drill (0132, request 3) share it.
struct ChoiceOptions: View {
    let options: [Question.Option]
    /// The options' language, for VoiceOver's voice.
    let lang: String?
    let rightIndex: Int?
    let feedback: AnswerFeedback?
    /// `-learningAnswerHints`: the right option's value is `answer`.
    let answerHints: Bool
    let onChoose: (Int) -> Void

    var body: some View {
        VStack(spacing: 12) {
            ForEach(Array(options.enumerated()), id: \.offset) { index, option in
                OptionButton(option: option, lang: lang, state: state(of: index)) {
                    onChoose(index)
                }
                .allowsHitTesting(feedback == nil)
                .accessibilityValue(accessibilityValue(of: index))
                .accessibilityIdentifier("exercise_option_\(index)")
            }
        }
    }

    private func state(of index: Int) -> OptionButton.Mark {
        guard let feedback else { return .open }
        if index == rightIndex { return .right }
        return index == feedback.chosenIndex ? .wrong : .closed
    }

    private func accessibilityValue(of index: Int) -> Text {
        switch state(of: index) {
        case .right: return Text("exercise.a11y.correct")
        case .wrong: return Text("exercise.a11y.wrong")
        case .open where answerHints && index == rightIndex: return Text(verbatim: "answer")
        case .open, .closed: return Text(verbatim: "")
        }
    }
}

private struct OptionButton: View {
    enum Mark {
        /// Waiting for an answer.
        case open
        case right
        /// The wrong choice.
        case wrong
        /// Another option, after the answer.
        case closed
    }

    let option: Question.Option
    /// The option's language: the meanings language or the word's.
    let lang: String?
    let state: Mark
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                LearnWordText(term: option.text, endings: option.endings, lang: lang)
                    .font(.body)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let symbol {
                    Image(systemName: symbol)
                        .font(.title3)
                        .foregroundStyle(tint)
                        .accessibilityHidden(true)
                }
            }
            .padding()
            .frame(minHeight: 52)
            .background(RoundedRectangle(cornerRadius: 12).fill(fill))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(tint, lineWidth: state == .open ? 1 : 2))
            .contentShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }

    private var symbol: String? {
        switch state {
        case .right: return "checkmark.circle.fill"
        case .wrong: return "xmark.circle.fill"
        case .open, .closed: return nil
        }
    }

    private var tint: Color {
        switch state {
        case .right: return .green
        case .wrong: return .red
        case .open, .closed: return Color(.separator)
        }
    }

    private var fill: Color {
        switch state {
        case .right: return .green.opacity(0.15)
        case .wrong: return .red.opacity(0.15)
        case .open, .closed: return Color(.secondarySystemBackground)
        }
    }
}

/// Slides up on an answer: "Right!" or "Right answer: write", and Continue;
/// Example beside it when the word has examples (0134, #178), Rule in the
/// drill when the question's tense has a grammar topic (0133, #174). The
/// drill (0132, #168) puts the whole tense above Continue (`detail`); taller
/// than `detailMaxHeight`, the result and the tense scroll.
struct FeedbackBar: View {
    /// The drill's Rule button: VoiceOver's label ("Grammar rule: Aorist")
    /// and what a tap does.
    struct Rule {
        let accessibilityLabel: String
        let action: () -> Void
    }

    let feedback: AnswerFeedback
    let detail: AnyView?
    let detailMaxHeight: CGFloat?
    /// Opens the example sheet; nil: no Example button.
    let onExample: (() -> Void)?
    /// Opens the grammar topic; nil: no Rule button.
    let rule: Rule?
    /// 0408, #442: the text of "Type the right answer once to go on."; nil:
    /// no such field.
    let retyped: Binding<String>?
    /// The retyped text is right: the field's border turns green.
    let retypeIsRight: Bool
    /// The retyped word's language, for the field's prompt.
    let retypeLanguage: String?
    /// Continue shows; false while the retyped answer is not right.
    let showsContinue: Bool
    let onContinue: () -> Void
    /// The result's and `detail`'s height, to fit the scroll to them.
    @State private var resultHeight: CGFloat = 0

    init(feedback: AnswerFeedback, detail: AnyView? = nil, detailMaxHeight: CGFloat? = nil,
         onExample: (() -> Void)? = nil, rule: Rule? = nil, retyped: Binding<String>? = nil,
         retypeIsRight: Bool = false, retypeLanguage: String? = nil, showsContinue: Bool = true,
         onContinue: @escaping () -> Void) {
        self.feedback = feedback
        self.detail = detail
        self.detailMaxHeight = detailMaxHeight
        self.onExample = onExample
        self.rule = rule
        self.retyped = retyped
        self.retypeIsRight = retypeIsRight
        self.retypeLanguage = retypeLanguage
        self.showsContinue = showsContinue
        self.onContinue = onContinue
    }

    private var isRight: Bool { feedback.outcome.isRight }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            let result = VStack(alignment: .leading, spacing: 12) {
                FeedbackResultLine(feedback: feedback)
                // 0408, #442: after a wrong or accent answer, where the letters differ.
                if let line = feedback.typedLine {
                    TypedDiffLine(line: line)
                }
                if let retyped {
                    RetypeField(text: retyped, isRight: retypeIsRight, lang: retypeLanguage)
                }
            }
            if let detail {
                let content = VStack(alignment: .leading, spacing: 12) {
                    result
                    detail
                }
                if let detailMaxHeight, detailMaxHeight > 0 {
                    ScrollView {
                        content
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { resultHeight = $0 }
                    }
                    .scrollBounceBehavior(.basedOnSize)
                    .frame(height: min(resultHeight, detailMaxHeight))
                } else {
                    content
                }
            } else if let detailMaxHeight, detailMaxHeight > 0, feedback.typedLine != nil || retyped != nil {
                // 0408, #442: the typed line and the retype field scroll when a large text does not fit.
                ScrollView {
                    result
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { resultHeight = $0 }
                }
                .scrollBounceBehavior(.basedOnSize)
                .frame(height: min(resultHeight, detailMaxHeight))
            } else {
                result
            }
            if !showsContinue {
                // 0408, #442: Continue waits for the retyped answer.
                if onExample != nil || rule != nil {
                    HStack(spacing: 12) {
                        sideButtons(fill: false)
                    }
                }
            } else if onExample != nil || rule != nil {
                // Side by side; stacked when the text is too large for that.
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 12) {
                        sideButtons(fill: false)
                        continueButton
                    }
                    VStack(spacing: 12) {
                        continueButton
                        sideButtons(fill: true)
                    }
                }
            } else {
                continueButton
            }
        }
        .padding()
        .frame(maxWidth: ExerciseRunView.maxWidth, alignment: .leading)
        .frame(maxWidth: .infinity)
        .background {
            Rectangle()
                .fill((isRight ? Color.green : Color.red).opacity(0.12))
                .background(.bar)
                .ignoresSafeArea(edges: .bottom)
        }
        .accessibilityElement(children: .contain)
        .accessibilityValue(Text(verbatim: feedback.outcome.rawValue))
        .accessibilityIdentifier("exercise_feedback")
    }

    private var continueButton: some View {
        Button(action: onContinue) {
            Text("exercise.continue")
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .tint(isRight ? .green : .red)
        .accessibilityIdentifier("exercise_continue")
    }

    /// Example and Rule, whichever the run gives.
    @ViewBuilder
    private func sideButtons(fill: Bool) -> some View {
        if let onExample {
            exampleButton(onExample, fills: fill)
        }
        if let rule {
            ruleButton(rule, fills: fill)
        }
    }

    /// `fills`: as wide as Continue, under it; else as wide as its label.
    private func exampleButton(_ action: @escaping () -> Void, fills: Bool) -> some View {
        Button(action: action) {
            Label("examples.button", systemImage: "text.quote")
                .frame(maxWidth: fills ? .infinity : nil)
                .fixedSize(horizontal: !fills, vertical: false)
        }
        .buttonStyle(.bordered)
        .controlSize(.large)
        .tint(isRight ? .green : .red)
        .accessibilityIdentifier("exercise_example_button")
    }

    /// 0133, #174: "Rule", after the answer only, so it never helps to
    /// answer and does not count in the answer's time.
    private func ruleButton(_ rule: Rule, fills: Bool) -> some View {
        Button(action: rule.action) {
            Label("grammar.rule", systemImage: "book")
                .frame(maxWidth: fills ? .infinity : nil)
                .fixedSize(horizontal: !fills, vertical: false)
        }
        .buttonStyle(.bordered)
        .controlSize(.large)
        .tint(isRight ? .green : .red)
        .accessibilityLabel(Text(verbatim: rule.accessibilityLabel))
        .accessibilityIdentifier("drill_rule_button")
    }

    /// The bar's text, also announced by VoiceOver. The word or meaning is
    /// isolated (FSI…PDI), so a Greek word keeps left to right in Arabic.
    static func lines(_ feedback: AnswerFeedback, locale: Locale) -> (title: String, detail: String?, chosen: String?) {
        let bundle = SettingsViewModel.localizedBundle(for: locale)
        let mark = locale.language.characterDirection == .rightToLeft ? "\u{200F}" : ""
        func text(_ key: String, _ argument: String? = nil) -> String {
            let format = bundle.localizedString(forKey: key, value: key, table: nil)
            guard let argument else { return format }
            return mark + String(format: format, locale: locale, "\u{2068}\(argument)\u{2069}")
        }
        // #337: the word with its gender endings, "αυτός, -ή, -ό".
        let answer = feedback.rightEndings.isEmpty ? feedback.rightAnswer
            : "\(feedback.rightAnswer), \(feedback.rightEndings)"
        switch feedback.outcome {
        case .right:
            return (text("exercise.right"), feedback.showsRightAnswer ? text("exercise.rightAnswer %@", answer) : nil, nil)
        case .accent:
            return (text("exercise.right"), text("exercise.mindAccent %@", answer), nil)
        case .wrong:
            return (text(feedback.mindTheAccent ? "exercise.mindAccent %@" : "exercise.rightAnswer %@", answer),
                    nil, feedback.chosen.map { youChose($0, locale: locale) })
        }
    }

    /// A line of `lines` with the word's endings (#337) in the secondary
    /// colour, as the options show them.
    static func styled(_ line: String, endings: String) -> AttributedString {
        var styled = AttributedString(line)
        if !endings.isEmpty, let range = styled.range(of: ", \(endings)\u{2069}", options: .backwards) {
            styled[range].foregroundColor = .secondary
        }
        return styled
    }

    /// "You chose: water · νερό" (`exercise.youChose`): the text and what it
    /// stands for, each isolated. A drill form's counterpart is its tense
    /// line, "Aorist · εμείς" (#299).
    static func youChose(_ chosen: ChosenOption, locale: Locale) -> String {
        let bundle = SettingsViewModel.localizedBundle(for: locale)
        let isRightToLeft = locale.language.characterDirection == .rightToLeft
        let counterpart = chosen.slot.map { DrillText.tenseLine($0, showsVoice: chosen.showsVoice, locale: locale) }
            ?? chosen.counterpart
        let format = bundle.localizedString(forKey: "exercise.youChose", value: "exercise.youChose", table: nil)
        return (isRightToLeft ? "\u{200F}" : "") + String(format: format, locale: locale, isolate(chosen.text),
                                                           isolate(counterpart))
    }

    /// "νερό · water": a word and its own meaning, for the pairs line (#299).
    static func pairLine(_ pair: (term: String, meaning: String), locale: Locale) -> String {
        let isRightToLeft = locale.language.characterDirection == .rightToLeft
        return (isRightToLeft ? "\u{200F}" : "") + "\(isolate(pair.term)) · \(isolate(pair.meaning))"
    }

    private static func isolate(_ text: String) -> String { "\u{2068}\(text)\u{2069}" }
}

/// The result line, as the bar and the example sheet show it: a check
/// mark or a cross, "Right!" or "Right answer: write", and "Mind the
/// accent" under it.
private struct FeedbackResultLine: View {
    let feedback: AnswerFeedback
    @Environment(\.locale) private var locale

    var body: some View {
        let isRight = feedback.outcome.isRight
        let lines = FeedbackBar.lines(feedback, locale: locale)
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: isRight ? "checkmark.circle.fill" : "xmark.circle.fill")
                .font(.title2)
                .foregroundStyle(isRight ? Color.green : Color.red)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                line(lines.title)
                    .font(.headline)
                if let detail = lines.detail {
                    line(detail)
                        .font(.subheadline)
                }
                if let chosen = lines.chosen {
                    Text(verbatim: chosen)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier("exercise_you_chose")
                }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// A line of the result. 0408, #443: the line with Dictation's sentence
    /// marks its words, and VoiceOver reads it, then "Words to check: …".
    @ViewBuilder
    private func line(_ text: String) -> some View {
        if let grade = feedback.dictation, let marked = DictationText.marked(text, grade: grade) {
            Text(marked)
                .accessibilityLabel(Text(verbatim: [text, DictationText.wordsToCheck(grade, locale: locale)]
                    .compactMap { $0 }.joined(separator: ". ")))
                .accessibilityValue(Text(verbatim: "\(grade.wordsToCheck.count)"))
                .accessibilityIdentifier("dictation_result")
        } else {
            Text(FeedbackBar.styled(text, endings: feedback.rightEndings))
        }
    }
}

// MARK: - Typed answers: Almost, the typed line, the retype field (0408, #442)

/// The typed line's text. Pure.
enum TypedLineText {
    /// "You typed: beautifull", the answer isolated (FSI…PDI), with the places
    /// that differ marked, never by colour alone: a changed letter underlined,
    /// an extra one struck through, a missing one a low line. All in red.
    static func attributed(_ line: TypedDiff.Line, locale: Locale) -> AttributedString {
        let bundle = SettingsViewModel.localizedBundle(for: locale)
        let format = bundle.localizedString(forKey: "exercise.youTyped %@", value: "exercise.youTyped %@", table: nil)
        let parts = format.components(separatedBy: "%@")
        let mark = locale.language.characterDirection == .rightToLeft ? "\u{200F}" : ""
        var text = AttributedString(mark + (parts.first ?? ""))
        text += AttributedString("\u{2068}")
        for place in line.marks {
            var piece = AttributedString(place.kind == .missing ? "_" : place.letter)
            switch place.kind {
            case .same:
                break
            case .changed:
                piece.underlineStyle = .single
                piece.foregroundColor = .red
            case .extra:
                piece.strikethroughStyle = .single
                piece.foregroundColor = .red
            case .missing:
                piece.foregroundColor = .red
            }
            text += piece
        }
        text += AttributedString("\u{2069}" + (parts.count > 1 ? parts[1...].joined(separator: "%@") : ""))
        return text
    }

    /// What VoiceOver reads: "You typed: beautifull. 1 letter differs."
    static func spoken(_ line: TypedDiff.Line, locale: Locale) -> String {
        let bundle = SettingsViewModel.localizedBundle(for: locale)
        let format = bundle.localizedString(forKey: "exercise.youTyped %@", value: "exercise.youTyped %@", table: nil)
        let mark = locale.language.characterDirection == .rightToLeft ? "\u{200F}" : ""
        let typed = mark + String(format: format, locale: locale, "\u{2068}\(line.typed)\u{2069}")
        let count = String(localized: "exercise.diff.count \(line.differing)", bundle: bundle, locale: locale)
        return typed + ". " + mark + count + "."
    }
}

/// "You typed: …" under the result. One element for VoiceOver.
struct TypedDiffLine: View {
    let line: TypedDiff.Line
    @Environment(\.locale) private var locale

    var body: some View {
        Text(TypedLineText.attributed(line, locale: locale))
            .font(.subheadline)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityLabel(Text(verbatim: TypedLineText.spoken(line, locale: locale)))
            .accessibilityIdentifier("exercise_typed_diff")
    }
}

/// "Almost": the first try was a slip. Its bar has no Continue: the field
/// stays above it, with Check and "Don't know". #473: with no typed line, the
/// first try named another word with the asked meaning: "Another word with this
/// meaning" (`SecondTryText`).
struct AlmostBar: View {
    /// The typed answer with its marks; nil for a synonym (#473).
    let line: TypedDiff.Line?
    let maxHeight: CGFloat
    @State private var contentHeight: CGFloat = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                SecondTryText(isSynonym: line == nil)
                if let line {
                    TypedDiffLine(line: line)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(height: maxHeight > 0 ? min(contentHeight, maxHeight) : nil)
        .padding()
        .frame(maxWidth: ExerciseRunView.maxWidth, alignment: .leading)
        .frame(maxWidth: .infinity)
        .background {
            Rectangle()
                .fill(Color.orange.opacity(0.12))
                .background(.bar)
                .ignoresSafeArea(edges: .bottom)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(line == nil ? "exercise_synonym" : "exercise_almost")
    }

    /// What VoiceOver announces: the line, then the typed answer and the count.
    /// #473: for a synonym, "Another word with this meaning".
    static func spoken(_ line: TypedDiff.Line?, locale: Locale) -> String {
        let bundle = SettingsViewModel.localizedBundle(for: locale)
        guard let line else {
            return bundle.localizedString(forKey: "exercise.synonym", value: "exercise.synonym", table: nil)
        }
        let almost = bundle.localizedString(forKey: "exercise.almost", value: "exercise.almost", table: nil)
        return almost + " " + TypedLineText.spoken(line, locale: locale)
    }
}

/// The headline of a second try (0408): "Almost" after a slip, or (#473) "Another
/// word with this meaning" after a synonym, with an orange mark.
struct SecondTryText: View {
    let isSynonym: Bool

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: "exclamationmark.circle.fill")
                .font(.title2)
                .foregroundStyle(Color.orange)
                .accessibilityHidden(true)
            Text(isSynonym ? LocalizedStringKey("exercise.synonym") : LocalizedStringKey("exercise.almost"))
                .font(.headline)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// "Almost" inside the scrolling content, under the answer field: the typed line first, so
/// it stays in view with the field above it, then the headline (accessibility sizes).
/// #473: a synonym has no typed line: the headline alone, scrolled into view.
struct AlmostInline: View {
    static let typedLineID = "almost_typed_line"
    /// The typed answer with its marks; nil for a synonym (#473).
    let line: TypedDiff.Line?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let line {
                TypedDiffLine(line: line)
                    .id(Self.typedLineID)
                SecondTryText(isSynonym: false)
            } else {
                SecondTryText(isSynonym: true)
                    .id(Self.typedLineID)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(line == nil ? "exercise_synonym" : "exercise_almost")
    }
}

/// "Type the right answer once to go on." (the setting): a field under the
/// right answer. The border is green once the text is right by the answer
/// mode. No log row, no sound.
struct RetypeField: View {
    @Binding var text: String
    let isRight: Bool
    let lang: String?
    @FocusState private var isFocused: Bool
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("exercise.retype")
                .font(.subheadline)
            TextField(text: $text, prompt: placeholder) {
                placeholder
            }
            .font(.title3)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .submitLabel(.done)
            .focused($isFocused)
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 10)
                .strokeBorder(isRight ? Color.green : Color(.separator), lineWidth: 2))
            .accessibilityIdentifier("exercise_retype_field")
        }
        .onAppear {
            isFocused = true
        }
    }

    private var placeholder: Text {
        guard let lang, lang != "und" else { return Text("exercise.typeWord") }
        return Text("exercise.typeIn \(LearnViewModel.languageNameInSentence(lang, locale: locale))")
    }
}

// MARK: - The example sheet (0134, #178)

/// After a new word's first answer, or from the bar's Example button: the
/// result line, the word as the question shows it, 1–3 examples with their
/// translation in the via, and Continue, which goes to the next question as
/// the bar's does. iPhone: half height, pulled up to full; full height at
/// accessibility text sizes. iPad: a form sheet. Continue stays at the bottom
/// while the examples scroll.
struct ExampleSheet: View {
    let content: ExampleSheetContent
    /// 0408, #442: false while the answer asks the right word once.
    var showsContinue = true
    let onContinue: () -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// #418: the word's forms line, shown under it; empty for other words.
    private var forms: String {
        GenderForms.isFormsLine(content.word.endings, lang: content.word.key.lang) ? content.word.endings : ""
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    FeedbackResultLine(feedback: content.feedback)
                    VStack(alignment: .leading, spacing: 8) {
                        LearnWordText(term: content.word.term, endings: forms.isEmpty ? content.word.endings : "",
                                      lang: content.word.key.lang)
                            .font(.title.bold())
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityAddTraits(.isHeader)
                            .accessibilityIdentifier("example_sheet_word")
                        FormsLineText(forms: forms, lang: content.word.key.lang)
                            .accessibilityIdentifier("example_sheet_forms")
                    }
                    ForEach(Array(content.examples.enumerated()), id: \.element.sentence.id) { index, example in
                        ExampleSentenceView(example: example, number: index + 1)
                    }
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            if showsContinue {
                Button(action: onContinue) {
                    Text("exercise.continue")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .tint(content.feedback.outcome.isRight ? .green : .red)
                .accessibilityIdentifier("example_sheet_continue")
                .padding()
                .background(.bar)
            }
        }
        .presentationDetents(dynamicTypeSize.isAccessibilitySize ? [.large] : [.medium, .large])
        .presentationDragIndicator(.visible)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("example_sheet")
    }
}

// MARK: - Summary

/// The end of a run: exercises, right answers in %, new words, reviewed
/// words and time, from the run's log rows (`ReviewSummary`), and the daily
/// goal's progress (E10). The drill (0132, #168) has no new or reviewed
/// words (`showsWords` false) and adds the run by tense, "Aorist · 4 of 5".
struct RunSummaryView: View {
    let summary: ReviewSummary
    let goal: GoalProgress?
    /// The new and reviewed words rows: a drill run has none.
    let showsWords: Bool
    /// The run by tense, in the tables' order (`ConjugationTense.ordered`).
    let byTense: [(tense: String, tally: Tally)]
    let onDone: () -> Void
    @Environment(\.locale) private var locale

    init(summary: ReviewSummary, goal: GoalProgress?, showsWords: Bool = true,
         byTense: [(tense: String, tally: Tally)] = [], onDone: @escaping () -> Void) {
        self.summary = summary
        self.goal = goal
        self.showsWords = showsWords
        self.byTense = byTense
        self.onDone = onDone
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(.green)
                    .accessibilityHidden(true)
                Text("run.summary.title")
                    .font(.title.bold())
                    .accessibilityAddTraits(.isHeader)
                VStack(spacing: 12) {
                    row("run.summary.exercises", id: "run_summary_exercises") {
                        Text(summary.exercises, format: .number)
                    }
                    row("run.summary.accuracy", id: "run_summary_accuracy") {
                        Text(summary.accuracy ?? 0, format: .percent.precision(.fractionLength(0)))
                    }
                    if showsWords {
                        row("run.summary.newWords", id: "run_summary_new_words") { Text(summary.newWords, format: .number) }
                        row("run.summary.reviewed", id: "run_summary_reviewed") {
                            Text(summary.reviewedWords, format: .number)
                        }
                    }
                    row("run.summary.time", id: "run_summary_time") {
                        Text(Duration.milliseconds(summary.timeMs), format: .time(pattern: .minuteSecond))
                    }
                    if let goal {
                        row("run.summary.goal", id: "run_summary_goal") {
                            Text("run.summary.goal.value \(goal.answered) \(goal.goal)")
                        }
                    }
                }
                .padding()
                .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemBackground)))
                if !byTense.isEmpty {
                    tenses
                }
                Button(action: onDone) {
                    Text("run.summary.done")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .accessibilityIdentifier("run_summary_done")
            }
            .padding()
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("run_summary")
    }

    /// "By tense": each tense of the run, "Aorist · 4 of 5"; the score's
    /// value is `4/5`, for UI tests.
    private var tenses: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("drill.summary.byTense")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            ForEach(byTense, id: \.tense) { item in
                LabeledContent {
                    Text("drill.summary.tenseScore \(item.tally.right) \(item.tally.answers)")
                        .monospacedDigit()
                        .accessibilityValue(Text(verbatim: "\(item.tally.right)/\(item.tally.answers)"))
                        .accessibilityIdentifier("drill_summary_tense_\(item.tense)")
                } label: {
                    Text(verbatim: ConjugationTense.title(of: item.tense, locale: locale))
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemBackground)))
    }

    /// A number; `id` on its value, for UI tests.
    private func row(_ title: LocalizedStringKey, id: String, @ViewBuilder value: () -> Text) -> some View {
        LabeledContent {
            value()
                .monospacedDigit()
                .accessibilityIdentifier(id)
        } label: {
            Text(title)
        }
    }
}

// MARK: - Conjugation drill (0132, #168)

// MARK: - Dictation (0408, #443)

/// Dictation's text after the answer. Pure.
enum DictationText {
    /// `line` with the sentence's words marked, never by colour alone: each
    /// wrong, missing or slip word bold, underlined and red, an accent word
    /// with a dotted underline; no marks after "Don't know". Nil when `line`
    /// does not hold the sentence.
    static func marked(_ line: String, grade: DictationGrader.Grade) -> AttributedString? {
        guard let found = line.range(of: grade.sentenceText) else { return nil }
        var text = AttributedString(line)
        guard !grade.isDontKnow else { return text }
        let offset = line.distance(from: line.startIndex, to: found.lowerBound)
        let characters = text.characters
        for (word, mark) in zip(grade.sentence, grade.marks) where mark != .right {
            let start = characters.index(characters.startIndex, offsetBy: offset + word.range.lowerBound)
            let end = characters.index(start, offsetBy: word.range.count)
            if mark == .accent {
                text[start..<end].underlineStyle = Text.LineStyle(pattern: .dot)
            } else {
                text[start..<end].inlinePresentationIntent = .stronglyEmphasized
                text[start..<end].underlineStyle = .single
                text[start..<end].foregroundColor = .red
            }
        }
        return text
    }

    /// "Words to check: γράψω, γράμμα" (`dictation.wordsToCheck`); nil when every word is right.
    static func wordsToCheck(_ grade: DictationGrader.Grade, locale: Locale) -> String? {
        let words = grade.wordsToCheck
        guard !words.isEmpty else { return nil }
        let bundle = SettingsViewModel.localizedBundle(for: locale)
        let format = bundle.localizedString(forKey: "dictation.wordsToCheck %@", value: "dictation.wordsToCheck %@",
                                            table: nil)
        let mark = locale.language.characterDirection == .rightToLeft ? "\u{200F}" : ""
        let formatter = ListFormatter()
        formatter.locale = locale
        let list = formatter.string(from: words) ?? words.joined(separator: ", ")
        return mark + String(format: format, locale: locale, "\u{2068}\(list)\u{2069}")
    }
}

/// The Dictation run, in a `fullScreenCover`: E4's run shell around Replay,
/// Slower, the field "Type what you hear", Check and "Don't know". The text
/// stays hidden until the answer; then the bar shows it with its words
/// marked, "You typed: …", the translation and the byline.
struct DictationRunView: View {
    @StateObject private var vm: DictationRunViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var height: CGFloat = 0

    /// As in `ExerciseRunView`: at accessibility sizes "Almost" goes under the field.
    private var almostInline: Bool { dynamicTypeSize.isAccessibilitySize }

    init(lang: String, meaningsLang: String?) {
        _vm = StateObject(wrappedValue: DictationRunViewModel(lang: lang, meaningsLang: meaningsLang))
    }

    var body: some View {
        VStack(spacing: 0) {
            RunHeader(answered: vm.answered, position: vm.position, total: vm.total) {
                dismiss()
            }
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack {
                if let feedback = vm.feedback {
                    FeedbackBar(feedback: feedback,
                                detail: feedback.dictation.map { grade in
                                    AnyView(DictationAnswerDetail(grade: grade, example: vm.item?.example))
                                },
                                detailMaxHeight: height / 2) {
                        Task { await vm.next() }
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                } else if let almost = vm.almost, !almostInline {
                    AlmostBar(line: almost, maxHeight: height / 2)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(.easeOut(duration: 0.2), value: vm.feedback)
            .animation(.easeOut(duration: 0.2), value: vm.almost)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
        .background(Color(.systemBackground))
        .sensoryFeedback(trigger: vm.feedback) { _, feedback in
            feedback.flatMap { vm.haptic(for: $0.outcome) }
        }
        .sensoryFeedback(trigger: vm.almost) { _, almost in
            almost == nil ? nil : vm.slipHaptic()
        }
        .onChange(of: vm.feedback) { _, feedback in
            guard let feedback else { return }
            let lines = FeedbackBar.lines(feedback, locale: locale)
            let check = feedback.dictation.flatMap { DictationText.wordsToCheck($0, locale: locale) }
            AccessibilityNotification.Announcement([lines.title, lines.detail, check].compactMap { $0 }
                .joined(separator: ". ")).post()
        }
        .onChange(of: vm.almost) { _, almost in
            guard let almost else { return }
            AccessibilityNotification.Announcement(AlmostBar.spoken(almost, locale: locale)).post()
        }
        .task {
            await vm.start()
        }
        .onDisappear {
            vm.leave()
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("exercise_view")
    }

    @ViewBuilder
    private var content: some View {
        switch vm.phase {
        case .loading:
            ProgressView()
        case .question:
            if let item = vm.item {
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 24) {
                            DictationQuestionView(vm: vm, almost: almostInline ? vm.almost : nil)
                            if let error = vm.errorMessage {
                                Text(error)
                                    .font(.footnote)
                                    .foregroundStyle(.red)
                            }
                        }
                        .padding()
                        .frame(maxWidth: ExerciseRunView.maxWidth, alignment: .leading)
                        .frame(maxWidth: .infinity)
                    }
                    .scrollDismissesKeyboard(.interactively)
                    // A new sentence starts at the top, with a fresh field.
                    .id(item)
                    .onChange(of: vm.almost) { _, almost in
                        guard almost != nil, almostInline else { return }
                        withAnimation { proxy.scrollTo(AlmostInline.typedLineID, anchor: .bottom) }
                    }
                }
            } else {
                ProgressView()
            }
        case .empty:
            ContentUnavailableView {
                Label("exercise.nothing", systemImage: "checkmark.circle")
            } description: {
                if let error = vm.errorMessage {
                    Text(error)
                }
            }
        case .summary:
            RunSummaryView(summary: vm.summary ?? ReviewSummary(), goal: vm.goalProgress) {
                dismiss()
            }
            .frame(maxWidth: ExerciseRunView.maxWidth)
        }
    }
}

/// Replay and Slower, the field with Check and "Don't know", and the sound
/// hint. After the answer only Replay stays above the disabled field. Each
/// button's accessibility value is its plays of this sentence, for UI tests;
/// none while VoiceOver runs.
private struct DictationQuestionView: View {
    @ObservedObject var vm: DictationRunViewModel
    let almost: TypedDiff.Line?
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            // Side by side; stacked when the text is too large for that (QA, #443: at the largest
            // sizes the labels broke letter by letter). A label never breaks inside its word.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) {
                    playButtons
                }
                VStack(alignment: .leading, spacing: 12) {
                    playButtons
                }
            }
            .buttonStyle(.bordered)
            .controlSize(.large)

            TypedAnswerField(text: $vm.typed, prompt: Text("dictation.prompt"), feedback: vm.feedback, almost: almost,
                             expected: vm.answerHints ? vm.sentence?.text : nil,
                             onCheck: { Task { await vm.check() } },
                             onDontKnow: { Task { await vm.dontKnow() } })

            Text("dictation.soundHint")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder
    private var playButtons: some View {
        Button { vm.replay() } label: {
            Label("dictation.replay", systemImage: "speaker.wave.2")
                .lineLimit(1)
                .minimumScaleFactor(0.5)
        }
        .accessibilityValue(Text(verbatim: voiceOver ? "" : "\(vm.plays)"))
        .accessibilityIdentifier("dictation_replay")
        if vm.feedback == nil {
            Button { vm.playSlower() } label: {
                Label("dictation.slower", systemImage: "tortoise")
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            }
            .accessibilityValue(Text(verbatim: voiceOver ? "" : "\(vm.slowerPlays)"))
            .accessibilityIdentifier("dictation_slower")
        }
    }
}

/// Under the marked sentence: "You typed: …" with extra words struck through,
/// the translation by learning's rule, when there is one, and the byline.
private struct DictationAnswerDetail: View {
    let grade: DictationGrader.Grade
    let example: ShownExample?
    @Environment(\.locale) private var locale

    var body: some View {
        let bundle = SettingsViewModel.localizedBundle(for: locale)
        VStack(alignment: .leading, spacing: 4) {
            if let line = grade.typedLine {
                Text(TypedLineText.attributed(line, locale: locale))
                    .font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityLabel(Text(verbatim: youTyped(line.typed, bundle: bundle)))
                    .accessibilityIdentifier("exercise_typed_diff")
            }
            if let example {
                if let translation = example.translation {
                    Text(ExampleText.spoken(translation.text, lang: translation.lang))
                        .font(ExampleSentenceView.translationFont)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("dictation_translation")
                }
                Text(verbatim: ExampleText.byline(example.sentence, translation: example.translation, bundle: bundle))
                    .font(ExampleSentenceView.bylineFont)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// "You typed: …", the answer isolated.
    private func youTyped(_ typed: String, bundle: Bundle) -> String {
        let format = bundle.localizedString(forKey: "exercise.youTyped %@", value: "exercise.youTyped %@", table: nil)
        let mark = locale.language.characterDirection == .rightToLeft ? "\u{200F}" : ""
        return mark + String(format: format, locale: locale, "\u{2068}\(typed)\u{2069}")
    }
}

/// A drill run, in a `fullScreenCover`: E4's run shell (close button,
/// progress, feedback bar, Continue) around `ConjugationQuestionView`; after
/// each answer the whole tense (`ConjugationTenseView`) in the feedback bar,
/// with Rule beside Continue when the tense has a grammar topic (0133,
/// #174), and at the end E4's summary with the run by tense. The content is
/// at most 600 pt wide and centred, and scrolls when it does not fit.
struct ConjugationRunView: View {
    @StateObject private var vm: ConjugationRunViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @Environment(\.layoutDirection) private var layoutDirection
    /// The run's height: the feedback bar takes at most half of it before
    /// its tense scrolls.
    @State private var height: CGFloat = 0
    /// The topic Rule shows in a sheet; nil when none. The run waits on the
    /// same answer's feedback meanwhile.
    @State private var ruleSheet: GrammarTopicSummary?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// As in `ExerciseRunView` (0408, #442, #408): at accessibility sizes "Almost" is part of the
    /// scrolling content, under the field, so a bar does not hide the field.
    private var almostInline: Bool { dynamicTypeSize.isAccessibilitySize }

    init(mode: ConjugationRunViewModel.Mode, meaningsLang: String) {
        _vm = StateObject(wrappedValue: ConjugationRunViewModel(mode: mode, meaningsLang: meaningsLang))
    }

    var body: some View {
        VStack(spacing: 0) {
            RunHeader(answered: vm.answered, position: vm.position, total: vm.total) {
                dismiss()
            }
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack {
                if let feedback = vm.feedback, let question = vm.question {
                    FeedbackBar(feedback: feedback,
                                detail: AnyView(VStack(alignment: .leading, spacing: 12) {
                                    ConjugationTenseView(question: question)
                                    if let example = vm.example {
                                        ExampleSentenceView(example: example, number: 1, identifier: "drill_example")
                                    }
                                }),
                                detailMaxHeight: height / 2,
                                rule: vm.ruleTopic.map { topic in
                                    FeedbackBar.Rule(accessibilityLabel: DrillText.ruleLabel(question.facet.tense,
                                                                                            locale: locale)) {
                                        ruleSheet = topic
                                    }
                                },
                                // 0408, #408: the retype field, and no Continue before it is right.
                                retyped: vm.requiresRetype ? $vm.retyped : nil, retypeIsRight: vm.retypeIsRight,
                                retypeLanguage: ConjugationPlanner.lang, showsContinue: vm.canContinue) {
                        Task { await vm.next() }
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                } else if let almost = vm.almost, !almostInline {
                    AlmostBar(line: almost, maxHeight: height / 2)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(.easeOut(duration: 0.2), value: vm.feedback)
            .animation(.easeOut(duration: 0.2), value: vm.almost)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
        .background(Color(.systemBackground))
        .sensoryFeedback(trigger: vm.feedback) { _, feedback in
            feedback.flatMap { vm.haptic(for: $0.outcome) }
        }
        .sensoryFeedback(trigger: vm.almost) { _, almost in
            almost == nil ? nil : vm.slipHaptic()
        }
        .onChange(of: vm.feedback) { _, feedback in
            guard let feedback else { return }
            let lines = FeedbackBar.lines(feedback, locale: locale)
            AccessibilityNotification.Announcement([lines.title, lines.detail, lines.chosen].compactMap { $0 }
                .joined(separator: ". ")).post()
        }
        .onChange(of: vm.almost) { _, almost in
            guard let almost else { return }
            AccessibilityNotification.Announcement(AlmostBar.spoken(almost, locale: locale)).post()
        }
        .task {
            await vm.start()
        }
        // #331: closing the run or leaving its screen stops the verb.
        .onDisappear {
            vm.leave()
        }
        .sheet(item: $ruleSheet) { topic in
            GrammarRuleSheet(topicID: topic.id)
                .environment(\.locale, locale)
                .environment(\.layoutDirection, layoutDirection)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("exercise_view")
    }

    @ViewBuilder
    private var content: some View {
        switch vm.phase {
        case .loading:
            ProgressView()
        case .question:
            if let question = vm.question {
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 24) {
                            ConjugationQuestionView(question: question, meaningsLang: vm.meaningsLang,
                                                    feedback: vm.feedback, answerHints: vm.answerHints,
                                                    spokenWord: vm.spokenWord, hint: vm.example?.translation,
                                                    typed: $vm.typed, almost: almostInline ? vm.almost : nil,
                                                    onCheck: { Task { await vm.check() } },
                                                    onDontKnow: { Task { await vm.dontKnow() } },
                                                    onTenseInfo: { vm.tenseInfo(isOpen: $0) }) { option in
                                Task { await vm.choose(option) }
                            }
                            if let error = vm.errorMessage {
                                Text(error)
                                    .font(.footnote)
                                    .foregroundStyle(.red)
                            }
                        }
                        .padding()
                        .frame(maxWidth: ExerciseRunView.maxWidth, alignment: .leading)
                        .frame(maxWidth: .infinity)
                    }
                    .scrollDismissesKeyboard(.interactively)
                    // A new question starts at the top.
                    .id(vm.position)
                    // The typed line ends at the foot of the view, with the field above it.
                    .onChange(of: vm.almost) { _, almost in
                        guard almost != nil, almostInline else { return }
                        withAnimation { proxy.scrollTo(AlmostInline.typedLineID, anchor: .bottom) }
                    }
                }
            } else {
                ProgressView()
            }
        case .empty:
            ContentUnavailableView {
                Label("exercise.nothing", systemImage: "checkmark.circle")
            } description: {
                if let error = vm.errorMessage {
                    Text(error)
                }
            }
        case .summary:
            RunSummaryView(summary: vm.summary ?? ReviewSummary(), goal: vm.goalProgress, showsWords: false,
                           byTense: vm.tenseScores) {
                dismiss()
            }
            .frame(maxWidth: ExerciseRunView.maxWidth)
        }
    }
}

/// The Rule sheet (0133, #174): the topic in its own stack, where its
/// words and related topics open, with Done. Nothing in it offers Practise
/// (`\.allowsPractise`), neither the topic nor a Definition opened from it.
struct GrammarRuleSheet: View {
    let topicID: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            GrammarTopicView(id: topicID)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text("welcome.done")
                        }
                        .accessibilityIdentifier("grammar_sheet_done")
                    }
                }
        }
        .environment(\.allowsPractise, false)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("grammar_sheet")
    }
}

/// "γράφω · to write · Aorist · εγώ" and four forms (0132, "A question"):
/// the verb as grammar books cite it, in the Greek voice; its translation
/// in the meanings language; the tense line, the form's name with an ⓘ
/// that explains it in a popover (#329); the person on a line of its own;
/// the small "passive" note of a verb with passive forms only; then E4's
/// options. With VoiceOver on, the name, the person and the note are one
/// stop as before #329 ("Aorist, εγώ, passive"), and the ⓘ is the next;
/// otherwise (UI tests) each is an element of its own.
///
/// A gap question (0408, #413) shows the cell's sentence with the form as a
/// gap and the verb in brackets (`GapSentenceView`), with its translation
/// under it; the tense line, ⓘ, person and notes wait for the answer and
/// then show under the sentence. The options are the same, or the field in a typed answer mode
/// (0408, #408).
struct ConjugationQuestionView: View {
    let question: ConjugationQuestion
    let meaningsLang: String
    let feedback: AnswerFeedback?
    let answerHints: Bool
    /// #331: the verb spoken as the question appeared, the verb's
    /// accessibility value; empty for none.
    var spokenWord = ""
    /// A gap question's translation, under the sentence.
    var hint: ExampleTranslation?
    /// 0408, #408: the typed answer of a typed question (`question.input`), with "Almost" under
    /// the field at accessibility sizes. A choice question ignores them.
    var typed: Binding<String> = .constant("")
    var almost: TypedDiff.Line?
    var onCheck: () -> Void = {}
    var onDontKnow: () -> Void = {}
    /// The ⓘ popover opened (true) or closed: its time is not the answer's.
    var onTenseInfo: (Bool) -> Void = { _ in }
    let onChoose: (Int) -> Void
    @Environment(\.locale) private var locale
    @Environment(\.layoutDirection) private var layoutDirection
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @State private var showsTenseInfo = false

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            if let gap = question.gap {
                VStack(alignment: .leading, spacing: 8) {
                    Text("exercise.gap.title")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("gap_title")
                    GapSentenceView(gap: gap, citation: question.verb.citation, hint: hint, spokenWord: spokenWord)
                    // The learner finds the tense and the person in the sentence.
                    if feedback != nil {
                        tenseBlock
                    }
                }
                .accessibilityElement(children: .contain)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    Text(AttributedString.learning(question.verb.citation, lang: ConjugationPlanner.lang))
                        .font(.largeTitle.bold())
                        .fixedSize(horizontal: false, vertical: true)
                        // VoiceOver turned on mid-question would read the verb twice.
                        .accessibilityValue(Text(verbatim: voiceOver ? "" : spokenWord))
                        .accessibilityIdentifier("drill_prompt_verb")
                    if !question.verb.translation.isEmpty {
                        Text(AttributedString.learning(question.verb.translation, lang: meaningsLang))
                            .font(.title3)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("drill_prompt_translation")
                    }
                    tenseBlock
                }
                // The ⓘ comes after the prompt, not between the form's name and
                // the person.
                .accessibilityElement(children: .contain)
            }
            if question.input == .typed {
                TypedAnswerField(text: typed, prompt: Text("exercise.typeForm"), feedback: feedback, almost: almost,
                                 expected: answerHints ? question.rightAnswer : nil,
                                 onCheck: onCheck, onDontKnow: onDontKnow)
            } else {
                ChoiceOptions(options: question.options.map { Question.Option(text: $0) },
                              lang: ConjugationPlanner.lang, rightIndex: question.rightIndex, feedback: feedback,
                              answerHints: answerHints, onChoose: onChoose)
            }
        }
        .onChange(of: showsTenseInfo) { _, isOpen in
            onTenseInfo(isOpen)
        }
    }

    /// The tense line with ⓘ, the person and the notes.
    private var tenseBlock: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                tenseLine
                tenseInfoButton
            }
            personLine
            passiveNote
            irregularNote
        }
    }

    private var tenseLine: some View {
        Text(verbatim: DrillText.formName(question, locale: locale))
            .font(.headline)
            .fixedSize(horizontal: false, vertical: true)
            // With VoiceOver on, this one stop also reads the person and the
            // note, which it then skips.
            .accessibilityLabel(Text(voiceOver ? DrillText.promptLabel(question, locale: locale)
                                               : DrillText.formLabel(question, locale: locale)))
            .accessibilityIdentifier("drill_prompt_tense")
    }

    /// ⓘ: what the form is for, in a popover, also on iPhone; on iPad it
    /// points at the button.
    private var tenseInfoButton: some View {
        Button {
            showsTenseInfo = true
        } label: {
            Image(systemName: "info.circle")
                .font(.headline)
                // A 44 pt target, wider with large text, that does not push
                // the person line down.
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
                .padding(.vertical, -11)
        }
        .buttonStyle(.borderless)
        .accessibilityLabel(Text(verbatim: DrillText.tenseInfoLabel(question.facet.tense, locale: locale)))
        .accessibilitySortPriority(-1)
        .accessibilityIdentifier("drill_tense_info")
        .popover(isPresented: $showsTenseInfo) {
            TenseInfoView(info: DrillText.tenseInfo(question.facet.tense, verb: question.verb, locale: locale))
                .environment(\.locale, locale)
                .environment(\.layoutDirection, layoutDirection)
                .presentationCompactAdaptation(.popover)
        }
    }

    /// The person, εγώ … αυτοί, on its own line in the accent colour.
    private var personLine: some View {
        Text(verbatim: question.person.pronoun)
            .font(.headline)
            .foregroundStyle(Color.accentColor)
            .accessibilityLabel(Text(DrillText.personLabel(question.person)))
            .accessibilityHidden(voiceOver)
            .accessibilityIdentifier("drill_prompt_person")
    }

    @ViewBuilder
    private var passiveNote: some View {
        if question.showsPassiveNote {
            Text("drill.passiveNote")
                .font(.caption)
                .foregroundStyle(.secondary)
                .accessibilityHidden(voiceOver)
                .accessibilityIdentifier("drill_passive_note")
        }
    }

    /// #363: under the passive note, so ήρθα has two lines.
    @ViewBuilder
    private var irregularNote: some View {
        if question.showsIrregularNote {
            Text("drill.irregularNote")
                .font(.caption)
                .foregroundStyle(.secondary)
                .accessibilityHidden(voiceOver)
                .accessibilityIdentifier("drill_irregular_note")
        }
    }
}

/// A sentence with a gap (0408, "The gap"): the text with four low lines
/// in the secondary colour where the form was, the verb's citation in
/// brackets after the gap when `citation` is given, and the translation
/// under it (`gap_hint`). VoiceOver reads the sentence as one element
/// (`gap_sentence`), with "blank" at the gap, then the citation; the Greek
/// or English words keep their own voice. In a right-to-left language the
/// sentence keeps left to right (FSI…PDI) and the line starts with U+200F
/// (#119). `spokenWord` is the verb the question spoke, the element's
/// value, for UI tests.
struct GapSentenceView: View {
    let gap: SentenceGap
    var citation: String?
    var hint: ExampleTranslation?
    var spokenWord = ""
    @Environment(\.locale) private var locale
    @Environment(\.layoutDirection) private var layoutDirection
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(sentence)
                .font(.title2)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityLabel(Text(gap.accessibilityLabel(
                    blank: SettingsViewModel.localizedString("exercise.gap.blank", locale: locale),
                    citation: citation, locale: locale)))
                // VoiceOver turned on mid-question would read the verb twice.
                .accessibilityValue(Text(verbatim: voiceOver ? "" : spokenWord))
                .accessibilityIdentifier("gap_sentence")
            if let hint {
                Text(ExampleText.spoken(hint.text, lang: hint.lang))
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("gap_hint")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// The sentence as drawn: the gap mark in the secondary colour, " (γράφω)"
    /// after it.
    private var sentence: AttributedString {
        var text = AttributedString.learning(gap.before, lang: gap.lang)
        var mark = AttributedString(SentenceGap.mark)
        mark.foregroundColor = .secondary
        text += mark
        if let citation, !citation.isEmpty {
            text += AttributedString.learning(" (\(citation))", lang: ConjugationPlanner.lang)
        }
        text += AttributedString.learning(gap.after, lang: gap.lang)
        guard layoutDirection == .rightToLeft else { return text }
        return AttributedString("\u{200F}\u{2068}") + text + AttributedString("\u{2069}")
    }
}

/// The ⓘ popover of the drill's tense line (#329): what the form is for,
/// then a Greek example, in the Greek voice and left to right also in
/// Arabic, with its translation in the UI language (none in Greek).
struct TenseInfoView: View {
    let info: DrillText.TenseInfo

    var body: some View {
        // Large text can make it taller than the screen: it scrolls then.
        ViewThatFits(in: .vertical) {
            content
            ScrollView { content }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("drill_tense_info_popover")
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(verbatim: info.explanation)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("drill_tense_info_text")
            if let example = info.example {
                VStack(alignment: .leading, spacing: 4) {
                    Text(AttributedString.learning(example, lang: ConjugationPlanner.lang))
                        .font(.body.italic())
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("drill_tense_info_example")
                    if let translation = info.translation {
                        Text(verbatim: translation)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("drill_tense_info_translation")
                    }
                }
            }
        }
        .multilineTextAlignment(.leading)
        .padding()
        .frame(width: 300, alignment: .leading)
    }
}

/// The whole tense by person after an answer (Kirill, 2026-10-22): each row
/// a Greek pronoun and every form of its cell, joined with " / " (one per
/// line when the line does not fit, #144's rule), the asked row in bold on
/// the accent background. The pronoun column is on the leading side, the
/// right in Arabic; Greek forms read left to right. VoiceOver reads a row
/// as "εγώ, έγραψα", and the asked one as selected.
struct ConjugationTenseView: View {
    typealias Person = ParadigmLayout.Person

    let question: ConjugationQuestion
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(question.tenseRows, id: \.person) { row in
                tenseRow(row.person, forms: row.forms)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("drill_tense_table")
    }

    private func tenseRow(_ person: Person, forms: [String]) -> some View {
        let isAsked = person == question.person
        return HStack(alignment: .firstTextBaseline, spacing: 16) {
            // As wide as the widest pronoun, so the forms line up.
            ZStack(alignment: .leading) {
                ForEach(Person.allCases, id: \.self) { Text(verbatim: $0.pronoun).hidden() }
                Text(verbatim: person.pronoun)
                    .foregroundStyle(.secondary)
            }
            ViewThatFits(in: .horizontal) {
                Text(verbatim: forms.joined(separator: " / "))
                    .fixedSize()
                Text(verbatim: forms.joined(separator: " /\n"))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .font(isAsked ? .body.bold() : .body)
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(RoundedRectangle(cornerRadius: 6).fill(isAsked ? Color.accentColor.opacity(0.18) : .clear))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(DrillText.rowLabel(person, forms: forms, locale: locale)))
        .accessibilityAddTraits(isAsked ? .isSelected : [])
        .accessibilityValue(Text(verbatim: isAsked ? "asked" : ""))
        .accessibilityIdentifier("drill_tense_row_\(person.rawValue)")
    }
}

// MARK: - Match the pairs (#160)

/// Match the pairs, in a `fullScreenCover`: the close button and the timer,
/// then the words and their meanings in two columns, the words on the
/// leading side (the right in Arabic). A tap selects a tile, a tap in the
/// other column grades the pair: a right pair disappears, a wrong one
/// flashes red with a cross. At the end, the round's time and mistakes,
/// with Next round and Done. The content is at most 600 pt wide, centred.
struct MatchPairsView: View {
    @StateObject private var vm: MatchPairsViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale

    init(lang: String, meaningsLang: String?) {
        _vm = StateObject(wrappedValue: MatchPairsViewModel(lang: lang, meaningsLang: meaningsLang))
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Color(.systemBackground))
        .sensoryFeedback(trigger: vm.feedback) { _, feedback in
            feedback.flatMap { vm.haptic(for: $0.outcome) }
        }
        .onChange(of: vm.feedback) { _, feedback in
            guard let feedback else { return }
            let key = feedback.outcome.isRight ? "match.a11y.matched" : "match.a11y.notAPair"
            let bundle = SettingsViewModel.localizedBundle(for: locale)
            // #299: a wrong pair's own pairs are read after "Not a pair".
            let pairs = feedback.outcome.isRight ? [] : vm.mismatchPairs.map { FeedbackBar.pairLine($0, locale: locale) }
            AccessibilityNotification.Announcement(([bundle.localizedString(forKey: key, value: key, table: nil)] + pairs)
                .joined(separator: ". ")).post()
        }
        .task {
            await vm.start()
        }
        // #340: closing the round or leaving its screen stops the sound.
        .onDisappear {
            vm.leave()
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("match_view")
    }

    private var header: some View {
        HStack(spacing: 16) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .frame(minWidth: 44, minHeight: 44)
            }
            .accessibilityLabel(Text("exercise.close"))
            .accessibilityIdentifier("exercise_close")
            Spacer()
            if vm.phase == .playing || vm.phase == .finished {
                TimelineView(.periodic(from: vm.startedAt, by: 1)) { context in
                    let elapsed = vm.elapsed(at: context.date)
                    Label {
                        Text(elapsed, format: .time(pattern: .minuteSecond))
                    } icon: {
                        Image(systemName: "timer")
                    }
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text("match.time"))
                    .accessibilityValue(Text(elapsed, format: .time(pattern: .minuteSecond)))
                    .accessibilityAddTraits(.updatesFrequently)
                    .accessibilityIdentifier("match_timer")
                }
            }
        }
        .padding(.horizontal)
        .padding(.top, 8)
        .frame(maxWidth: ExerciseRunView.maxWidth)
    }

    @ViewBuilder
    private var content: some View {
        switch vm.phase {
        case .loading:
            ProgressView()
        case .unavailable:
            ContentUnavailableView {
                Label("learn.trainer.match.disabled \(MatchRound.size)", systemImage: "square.grid.2x2")
            } description: {
                if let error = vm.errorMessage {
                    Text(error)
                }
            }
        case .playing:
            if let round = vm.round {
                board(round)
            }
        case .finished:
            MatchResultView(time: vm.elapsed(at: Date()), mistakes: vm.round?.mistakes ?? 0,
                            error: vm.errorMessage) {
                Task { await vm.nextRound() }
            } onDone: {
                dismiss()
            }
            .frame(maxWidth: ExerciseRunView.maxWidth)
        }
    }

    /// The two columns, each tile as tall as the others of its column.
    private func board(_ round: MatchRound) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("match.prompt")
                    .font(.title2.bold())
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                HStack(alignment: .top, spacing: 12) {
                    column(round, words: true)
                    column(round, words: false)
                }
                .fixedSize(horizontal: false, vertical: true)
                .animation(.easeOut(duration: 0.2), value: round)
                .animation(.easeOut(duration: 0.2), value: vm.flashing)
                if !vm.mismatchPairs.isEmpty {
                    // #299: each tapped tile's own pair, until the next tap.
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(Array(vm.mismatchPairs.enumerated()), id: \.offset) { _, pair in
                            Text(verbatim: FeedbackBar.pairLine(pair, locale: locale))
                        }
                    }
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("match_mismatch")
                }
                if let error = vm.errorMessage {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }
            .padding()
            .frame(maxWidth: ExerciseRunView.maxWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    /// The words (`match_word_0…4`) or the meanings (`match_meaning_0…4`),
    /// top to bottom. A matched tile keeps its place, hidden.
    private func column(_ round: MatchRound, words: Bool) -> some View {
        let order = words ? round.wordColumn : round.meaningColumn
        return VStack(spacing: 12) {
            ForEach(Array(order.enumerated()), id: \.offset) { position, index in
                let tile: MatchRound.Tile = words ? .word(position) : .meaning(position)
                let word = round.words[index]
                // #418: a forms line does not fit a tile (it ran past its edges): be, do and have show alone.
                MatchTile(text: words ? word.term : word.meaning,
                          endings: words && !GenderForms.isFormsLine(word.endings, lang: word.key.lang) ? word.endings : "",
                          lang: words ? word.key.lang : vm.meaningsLang, mark: mark(of: tile, index, in: round),
                          value: hint(for: tile, index, in: round),
                          identifier: words ? "match_word_\(position)" : "match_meaning_\(position)") {
                    Task { await vm.tap(tile) }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(words ? "match.words" : "match.meanings"))
    }

    private func mark(of tile: MatchRound.Tile, _ index: Int, in round: MatchRound) -> MatchTile.Mark {
        if round.matched.contains(index) { return .matched }
        if vm.flashing.contains(tile) { return .wrong }
        return round.selection == tile ? .selected : .open
    }

    /// `-learningAnswerHints`: while a tile is selected, its pair in the
    /// other column has the value `answer`.
    private func hint(for tile: MatchRound.Tile, _ index: Int, in round: MatchRound) -> Text {
        guard vm.answerHints, let selected = round.selection, selected.isWord != tile.isWord,
              round.word(at: selected) == index else { return Text(verbatim: "") }
        return Text(verbatim: "answer")
    }
}

/// A tile: a word with its endings, or a meaning. Selected, it has a
/// thicker accent border and VoiceOver's "Selected"; a wrong pair's tiles
/// turn red with a cross; a matched tile fades out, keeping its place, and
/// leaves VoiceOver.
private struct MatchTile: View {
    enum Mark {
        case open, selected, wrong, matched
    }

    let text: String
    let endings: String
    /// The text's language, for VoiceOver's voice; nil: the UI language's.
    let lang: String?
    let mark: Mark
    /// The accessibility value: `answer` under `-learningAnswerHints`.
    let value: Text
    let identifier: String
    let action: () -> Void

    var body: some View {
        if mark == .matched {
            // Not a button any more: hidden from sight and from VoiceOver.
            face
                .hidden()
                .accessibilityHidden(true)
        } else {
            Button(action: action) {
                face
            }
            .buttonStyle(.plain)
            .accessibilityValue(value)
            .accessibilityAddTraits(mark == .selected ? .isSelected : [])
            .accessibilityIdentifier(identifier)
        }
    }

    private var face: some View {
        HStack(spacing: 6) {
            LearnWordText(term: text, endings: endings, lang: lang)
                .font(.body)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            if mark == .wrong {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.red)
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, minHeight: 52, maxHeight: .infinity)
        .background(RoundedRectangle(cornerRadius: 12).fill(fill))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(tint, lineWidth: mark == .open ? 1 : 2))
        .contentShape(RoundedRectangle(cornerRadius: 12))
    }

    private var tint: Color {
        switch mark {
        case .selected: return .accentColor
        case .wrong: return .red
        case .open, .matched: return Color(.separator)
        }
    }

    private var fill: Color {
        switch mark {
        case .selected: return Color.accentColor.opacity(0.15)
        case .wrong: return .red.opacity(0.15)
        case .open, .matched: return Color(.secondarySystemBackground)
        }
    }
}

/// The end of a round: its time and mistakes, Next round and Done.
private struct MatchResultView: View {
    let time: Duration
    let mistakes: Int
    /// #464: a failed write of an answer; Next round writes it again.
    let error: String?
    let onNextRound: () -> Void
    let onDone: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(.green)
                    .accessibilityHidden(true)
                Text("match.result.title")
                    .font(.title.bold())
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)
                VStack(spacing: 12) {
                    LabeledContent {
                        Text(time, format: .time(pattern: .minuteSecond))
                            .monospacedDigit()
                            .accessibilityIdentifier("match_result_time")
                    } label: {
                        Text("match.time")
                    }
                    LabeledContent {
                        Text(mistakes, format: .number)
                            .monospacedDigit()
                            .accessibilityIdentifier("match_result_mistakes")
                    } label: {
                        Text("match.result.mistakes")
                    }
                }
                .padding()
                .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemBackground)))
                VStack(spacing: 12) {
                    Button(action: onNextRound) {
                        Text("match.nextRound")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .accessibilityIdentifier("match_next_round")
                    Button(action: onDone) {
                        Text("match.done")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .accessibilityIdentifier("match_done")
                }
                if let error {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .accessibilityIdentifier("match_error")
                }
            }
            .padding()
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("match_result")
    }
}
