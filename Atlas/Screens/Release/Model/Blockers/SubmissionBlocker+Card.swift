//
//  SubmissionBlocker+Card.swift
//  Atlas
//

import Foundation

// The version card's line for a blocker: what's missing, why it matters
// and the button that opens its fix. The build and What's New have lines
// of their own, which also say when they're fine.
extension SubmissionBlocker {
    /// Nil for the build and What's New.
    func check(version: String) -> ReleaseCheck? {
        switch self {
        case .build, .whatsNew:
            nil
        case .encryption:
            ReleaseCheck(
                kind: .encryption, isOK: false,
                title: String(localized: "Export Compliance needs an answer", comment: "kind:title · version card"),
                detail: String(localized: "Whether \(version) uses encryption. Submit for Review asks it.", comment: "kind:description · version card"),
                buttonTitle: String(localized: "Answer"), destination: destination
            )
        case .reviewInformation:
            ReleaseCheck(
                kind: .reviewInformation, isOK: false, title: String(localized: "App Review information is incomplete"),
                detail: String(localized: "App Review needs a contact, and the demo account when sign-in is required"),
                buttonTitle: String(localized: "Open"), destination: destination
            )
        case let .appCompliance(toAnswer, toEnter, _):
            ReleaseCheck(
                kind: .appCompliance, isOK: false, title: Self.complianceTitle(toAnswer: toAnswer, toEnter: toEnter),
                detail: toAnswer > 0
                    ? String(localized: "Rules for some countries or kinds of apps. Only you can answer them.", comment: "kind:description · version card")
                    : String(
                        localized: "Answered here. Apple’s API can’t take them, so App Store Connect needs them.", comment: "kind:description · version card"
                    ),
                buttonTitle: String(localized: "Open"), destination: destination
            )
        case let .ageRating(unanswered):
            ReleaseCheck(
                kind: .ageRating, isOK: false,
                title: unanswered.count == 1
                    ? String(localized: "1 Age Rating question has no answer", comment: "kind:title · version card")
                    : String(localized: "\(unanswered.count) Age Rating questions have no answer", comment: "kind:title · version card"),
                detail: String(localized: "Apple sets the age rating from them, and App Review needs every one.", comment: "kind:description · version card"),
                buttonTitle: String(localized: "Answer"), destination: destination
            )
        case let .screenshots(primary, display):
            ReleaseCheck(
                kind: .screenshots, isOK: false,
                title: display == .iPhone
                    ? String(localized: "No screenshots in \(primary.name)", comment: "kind:title · version card")
                    : String(localized: "No \(display.title) screenshots in \(primary.name)", comment: "kind:title · version card, a device, then a language"),
                detail: String(localized: "App Review needs at least one set in the primary language.", comment: "kind:description · version card"),
                buttonTitle: String(localized: "Open"), destination: destination
            )
        }
    }

    private static func complianceTitle(toAnswer: Int, toEnter: Int) -> String {
        if toAnswer > 0 {
            return toAnswer == 1
                ? String(localized: "App Compliance needs 1 answer", comment: "kind:title · version card")
                : String(localized: "App Compliance needs \(toAnswer) answers", comment: "kind:title · version card")
        }
        return toEnter == 1
            ? String(localized: "Enter 1 App Compliance answer in App Store Connect", comment: "kind:title · version card")
            : String(localized: "Enter \(toEnter) App Compliance answers in App Store Connect", comment: "kind:title · version card")
    }
}
