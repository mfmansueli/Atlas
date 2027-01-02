//
//  PageTestOutcome.swift
//  Atlas
//

import Foundation

/// How making a page test ended. It never says a test was made when it
/// wasn't.
enum PageTestOutcome: Hashable, Sendable {
    /// Apple has to look at it first: it waits for the one submission.
    case needsReview(testID: String)
    case started(testID: String)
    /// Made, but Apple didn't start it: it waits on the page.
    case notStarted(testID: String, AppleErrorCopy)
    /// Apple allows one test at a time, and there's one already.
    case inProgress(name: String?, state: String)
    /// Nothing is at Apple, or the copy says what is left there.
    case failed(AppleErrorCopy)
    /// The person stopped it.
    case cancelled(String)

    var isMade: Bool {
        switch self {
        case .needsReview, .started, .notStarted: true
        case .inProgress, .failed, .cancelled: false
        }
    }

    /// What went wrong, for the sheet; nil when the test is there.
    var problem: AppleErrorCopy? {
        switch self {
        case .needsReview, .started: nil
        case let .notStarted(_, copy), let .failed(copy): copy
        case let .cancelled(text): AppleErrorCopy(summary: text, details: nil)
        case let .inProgress(name?, state):
            AppleErrorCopy(
                summary: String(
                    localized: "“\(name)” is already at Apple, \(state). Apple allows one test at a time.",
                    comment: "kind:error · page test; the second variable is its state, “running”"
                ),
                details: nil
            )
        case let .inProgress(nil, state):
            AppleErrorCopy(
                summary: String(
                    localized: "A test is already at Apple, \(state). Apple allows one at a time.",
                    comment: "kind:error · page test; the variable is its state, “running”"
                ),
                details: nil
            )
        }
    }
}
