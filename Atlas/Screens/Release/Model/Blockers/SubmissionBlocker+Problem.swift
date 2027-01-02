//
//  SubmissionBlocker+Problem.swift
//  Atlas
//

import Foundation

// A blocker as a sentence, for the Submit sheet's version row.
extension SubmissionBlocker {
    /// "What’s New is missing in Swedish."
    var problemText: String {
        switch self {
        case .build(isOneReady: true):
            String(localized: "It has no build yet. Choose one.", comment: "kind:description · why a version can’t be submitted")
        case .build:
            String(localized: "It needs a build from Xcode.", comment: "kind:description · why a version can’t be submitted")
        case let .whatsNew(missing) where missing.count == 1:
            String(localized: "What’s New is missing in \(missing[0].name).", comment: "kind:description · why a version can’t be submitted")
        case let .whatsNew(missing):
            String(localized: "What’s New is missing in \(ReviewText.languages(missing.count)).", comment: "kind:description · why a version can’t be submitted")
        case .encryption:
            String(localized: "Apple asks if it uses encryption.", comment: "kind:description · why a version can’t be submitted")
        case .reviewInformation:
            String(localized: "App Review needs a way to contact you.", comment: "kind:description · why a version can’t be submitted")
        case .appCompliance:
            String(localized: "Some countries ask for more before they sell it.", comment: "kind:description · why a version can’t be submitted")
        case let .ageRating(unanswered) where unanswered.count == 1:
            String(localized: "1 age rating question has no answer.", comment: "kind:description · why a version can’t be submitted")
        case let .ageRating(unanswered):
            String(localized: "\(unanswered.count) age rating questions have no answer.", comment: "kind:description · why a version can’t be submitted")
        case let .screenshots(primary, .iPhone):
            String(localized: "It has no screenshot in \(primary.name).", comment: "kind:description · why a version can’t be submitted")
        case let .screenshots(primary, display):
            String(
                localized: "It has no \(display.title) screenshot in \(primary.name).",
                comment: "kind:description · why a version can’t be submitted: a device, then a language"
            )
        }
    }

    var problem: ReviewItem.Problem {
        ReviewItem.Problem(text: problemText, destination: destination)
    }
}
