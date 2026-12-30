//
//  OverviewQuestionDraftStore.swift
//  Atlas
//

import Foundation
import Observation

/// The answers given on the Overview and not saved yet, per app: Finish
/// Later keeps them on this Mac, and the card says how many are left.
@MainActor
@Observable
final class OverviewQuestionDraftStore: AppKeyedStore {
    static let shared = OverviewQuestionDraftStore(defaults: sharedDefaults)

    typealias Answers = [OverviewQuestion.ID: OverviewQuestion.Choice.ID]

    private var drafts: [StoreApp.ID: Answers]
    @ObservationIgnored private let defaults: UserDefaults?
    static let key = "overview.questionDrafts"

    /// Tests and debug scenes keep theirs in memory.
    private static var sharedDefaults: UserDefaults? {
        #if DEBUG
        if UnitTestHost.isRunning || DebugScene.requestedID != nil { return nil }
        #endif
        return .standard
    }

    init(defaults: UserDefaults? = .standard) {
        self.defaults = defaults
        let data = defaults?.data(forKey: Self.key)
        drafts = data.flatMap { try? JSONDecoder().decode([StoreApp.ID: Answers].self, from: $0) } ?? [:]
    }

    func answers(for appID: StoreApp.ID) -> Answers {
        drafts[appID] ?? [:]
    }

    /// The drafts that answer one of `questions`: a question Apple stopped
    /// asking, or an answer it no longer offers, doesn't count.
    func answers(for appID: StoreApp.ID, to questions: [OverviewQuestion]) -> Answers {
        let kept = answers(for: appID)
        return Dictionary(uniqueKeysWithValues: questions.compactMap { question in
            question.choice(kept[question.id]).map { (question.id, $0.id) }
        })
    }

    func set(_ answers: Answers, for appID: StoreApp.ID) {
        guard answers != self.answers(for: appID) else { return }
        drafts[appID] = answers.isEmpty ? nil : answers
        guard let data = try? JSONEncoder().encode(drafts) else { return }
        defaults?.set(data, forKey: Self.key)
    }

    // MARK: - Start Over in the Sample App

    func takeOut(_ appID: StoreApp.ID) -> @MainActor () -> Void {
        let kept = answers(for: appID)
        set([:], for: appID)
        return { self.set(kept, for: appID) }
    }
}
