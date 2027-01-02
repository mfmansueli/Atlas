//
//  SubmissionBlocker+Watch.swift
//  Atlas
//

import Foundation

// A blocker in Look for Improvements' words, for the assistant's prompt
// (in English, like the prompt), and the kinds it says.
extension SubmissionBlocker {
    /// "3 Age Rating questions", "the encryption question in Export
    /// Compliance".
    var promptSummary: String {
        switch self {
        case let .build(isOneReady): isOneReady ? "a build chosen" : "a build uploaded from Xcode"
        case let .whatsNew(missing): missing.count == 1 ? "What's New in 1 language" : "What's New in \(missing.count) languages"
        case .encryption: "the encryption question in Export Compliance"
        case .reviewInformation: "App Review's contact information"
        case let .appCompliance(toAnswer, toEnter, _):
            toAnswer > 0
                ? (toAnswer == 1 ? "1 App Compliance answer" : "\(toAnswer) App Compliance answers")
                : (toEnter == 1 ? "1 App Compliance answer entered in App Store Connect" : "\(toEnter) App Compliance answers entered in App Store Connect")
        case let .ageRating(unanswered): unanswered.count == 1 ? "1 Age Rating question" : "\(unanswered.count) Age Rating questions"
        case let .screenshots(primary, .iPhone): "screenshots in \(primary.name)"
        case let .screenshots(primary, display): "\(display.title) screenshots in \(primary.name)"
        }
    }

    /// Only the answers the person gives: the build and What's New have
    /// findings of their own (What's New with the project's commits).
    var isWatched: Bool {
        switch self {
        case .build, .whatsNew: false
        case .encryption, .reviewInformation, .appCompliance, .ageRating, .screenshots: true
        }
    }
}
