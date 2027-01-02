//
//  PageTestSuggestion.swift
//  Atlas
//

import Foundation

/// What an assistant suggests for an app's page test, waiting for the
/// person on the page test's page. Nothing in it is at Apple.
struct PageTestSuggestion: Hashable, Sendable, Identifiable {
    enum Action: Hashable, Sendable {
        /// A test with these versions.
        case prepare(PageTestDraft)
        /// The page takes one version of the running test.
        case use(testID: String, versionID: String, title: String)
        case stop(testID: String)
    }

    /// "pts-…", which the assistant withdraws it with.
    var id: String
    var action: Action
    /// The assistant's name, e.g. "Claude Code".
    var client: String
    /// Why, in one sentence.
    var why: String
    var layers: SuggestionLayers?
    var receivedAt = Date.now

    var draft: PageTestDraft? {
        if case let .prepare(draft) = action { draft } else { nil }
    }

    /// Whether it's still about what the page shows.
    func applies(to stage: PageTestStage) -> Bool {
        switch (action, stage) {
        case (.prepare, .preparing): true
        case let (.use(testID, versionID, _), .running(test)): test.experiment.id == testID && test.version(id: versionID) != nil
        case let (.stop(testID), .running(test)): test.experiment.id == testID
        default: false
        }
    }

    /// "Claude Code suggests using Version B on your page."
    var title: String {
        switch action {
        case let .prepare(draft) where draft.versions.count == 1:
            String(localized: "\(client.asSubject) suggests a page test with 1 version", comment: "kind:title · page test, the variable is the assistant")
        case let .prepare(draft):
            String(
                localized: "\(client.asSubject) suggests a page test with \(draft.versions.count) versions",
                comment: "kind:title · page test, the first variable is the assistant"
            )
        case let .use(_, _, version):
            String(localized: "\(client.asSubject) suggests using \(version)", comment: "kind:title · page test, “Claude Code suggests using Version B”")
        case .stop:
            String(localized: "\(client.asSubject) suggests stopping the test", comment: "kind:title · page test, the variable is the assistant")
        }
    }

    /// The button that goes on with it; every one still asks.
    var buttonTitle: String {
        switch action {
        case let .prepare(draft) where draft.versions.count == 1: String(localized: "Add the Version", comment: "kind:button · page test, a suggested version")
        case .prepare: String(localized: "Add These Versions", comment: "kind:button · page test, the suggested versions")
        case let .use(_, _, version): String(localized: "Use \(version)…", comment: "kind:button · page test, “Use Version B…”")
        case .stop: String(localized: "Stop Test…", comment: "kind:button · page test")
        }
    }
}
