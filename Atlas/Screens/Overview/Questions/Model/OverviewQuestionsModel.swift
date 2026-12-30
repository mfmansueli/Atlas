//
//  OverviewQuestionsModel.swift
//  Atlas
//

import Foundation
import Observation

/// The questions sheet: one question at a time, then every answer to check
/// before they're saved in App Store Connect.
@MainActor
@Observable
final class OverviewQuestionsModel: Identifiable {
    enum Page: Hashable {
        case question(Int)
        /// "Check your answers".
        case review
    }

    let appID: StoreApp.ID
    let questions: [OverviewQuestion]
    private(set) var answers: OverviewQuestionDraftStore.Answers
    private(set) var page: Page
    private(set) var isSaving = false
    /// Why Apple didn't take the answers; they stay here.
    private(set) var error: AppleErrorCopy?
    /// Change on "Check your answers": Continue goes back there.
    private var isChanging = false

    @ObservationIgnored private let drafts: OverviewQuestionDraftStore
    @ObservationIgnored private let send: @MainActor ([OverviewQuestion: OverviewQuestion.Choice.ID]) async throws -> Void

    init(
        appID: StoreApp.ID, questions: [OverviewQuestion], drafts: OverviewQuestionDraftStore = .shared,
        send: @escaping @MainActor ([OverviewQuestion: OverviewQuestion.Choice.ID]) async throws -> Void
    ) {
        self.appID = appID
        self.questions = questions
        self.drafts = drafts
        self.send = send
        let kept = drafts.answers(for: appID, to: questions)
        answers = kept
        page = questions.firstIndex { kept[$0.id] == nil }.map(Page.question) ?? .review
    }

    // MARK: - Where it is

    var question: OverviewQuestion? {
        guard case let .question(index) = page, questions.indices.contains(index) else { return nil }
        return questions[index]
    }

    /// The question's place; nil on "Check your answers".
    var index: Int? {
        if case let .question(index) = page { return index }
        return nil
    }

    /// The chosen answer of the question on screen.
    var choice: OverviewQuestion.Choice? {
        question.flatMap { $0.choice(answers[$0.id]) }
    }

    var canContinue: Bool { choice != nil }

    var canGoBack: Bool { isChanging || index != 0 }

    var isComplete: Bool { questions.allSatisfy { answers[$0.id] != nil } }

    func isAnswered(_ question: OverviewQuestion) -> Bool {
        answers[question.id] != nil
    }

    // MARK: - Answering

    /// Kept at once, so closing the sheet or quitting loses nothing.
    func choose(_ id: OverviewQuestion.Choice.ID) {
        guard let question, question.choice(id) != nil else { return }
        answers[question.id] = id
        error = nil
        drafts.set(answers, for: appID)
    }

    /// The arrow keys: the first answer, then up and down through them.
    func moveChoice(by step: Int) {
        guard let question else { return }
        guard let current = question.choices.firstIndex(where: { $0.id == answers[question.id] }) else {
            question.choices.first.map { choose($0.id) }
            return
        }
        choose(question.choices[min(max(current + step, 0), question.choices.count - 1)].id)
    }

    /// The next question without an answer, whichever order they were
    /// given in; "Check your answers" after the last.
    func next() {
        guard case let .question(index) = page, canContinue else { return }
        let following = questions.indices.map { questions[(index + 1 + $0) % questions.count] }
        if !isChanging, let open = following.first(where: { answers[$0.id] == nil }), let place = questions.firstIndex(of: open) {
            page = .question(place)
        } else {
            page = .review
        }
        isChanging = false
    }

    func back() {
        switch page {
        case .question where isChanging:
            page = .review
            isChanging = false
        case let .question(index) where index > 0:
            page = .question(index - 1)
        case .question:
            break
        case .review:
            error = nil
            page = .question(max(questions.count - 1, 0))
        }
    }

    func change(_ question: OverviewQuestion) {
        guard let index = questions.firstIndex(of: question) else { return }
        error = nil
        isChanging = true
        page = .question(index)
    }

    // MARK: - Saving

    /// Saves them in App Store Connect; true once Apple has them. The
    /// answers stay when it couldn't.
    func save() async -> Bool {
        guard isComplete, !isSaving else { return false }
        isSaving = true
        error = nil
        defer { isSaving = false }
        do {
            try await send(Dictionary(uniqueKeysWithValues: questions.compactMap { question in answers[question.id].map { (question, $0) } }))
            drafts.set([:], for: appID)
            return true
        } catch {
            self.error = (error as? AgeRatingAnswerRefusal)?.copy
                ?? AppleErrorCopy(String(localized: "Your answers weren’t saved.", comment: "kind:error"), error: error)
            return false
        }
    }
}
