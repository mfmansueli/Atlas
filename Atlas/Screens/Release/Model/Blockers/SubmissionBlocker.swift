//
//  SubmissionBlocker.swift
//  Atlas
//

import Foundation

/// One thing that stops a version from going to App Review, and where it's
/// fixed. The version card, the Submit sheet, get_release and Look for
/// Improvements read the same list (`SubmissionFacts.blockers`), so none
/// of them lets through what another one stops.
enum SubmissionBlocker: Identifiable, Hashable, Sendable {
    /// No build chosen: one is ready to choose, or none is uploaded yet.
    case build(isOneReady: Bool)
    /// Languages with nothing to send as What's New (a suggestion waiting
    /// counts as missing until it's accepted).
    case whatsNew(missing: [StoreLocale])
    /// No encryption answer for the build (Export Compliance).
    case encryption
    /// App Review's contact, or the demo account sign-in needs.
    case reviewInformation
    /// App Compliance: regulations to answer, else answers to enter in App
    /// Store Connect, whose API can't take them. `asked` of the ones to
    /// answer are the questions the version card asks; the others are a
    /// filing or a license some countries want before they sell the app.
    case appCompliance(toAnswer: Int, toEnter: Int, asked: Int = 0)
    /// Age Rating questions without an answer.
    case ageRating(unanswered: [AgeRatingQuestion])
    /// The primary language has no screenshot in App Store Connect on any
    /// device; `displayType` is the one its page opens on, named in the words
    /// unless it's iPhone.
    case screenshots(primary: StoreLocale, displayType: ScreenshotDisplayType)

    /// Where a blocker is fixed.
    enum Destination: Hashable, Sendable {
        /// The Submit sheet asks it: the build, the encryption question.
        case submitSheet
        /// A section, on the page or language that fixes it.
        case section(AppWorkspaceSection, WorkspaceIntent?)
        /// Review & Push, on the app's changes.
        case reviewPush

        /// The section it's in, when it's in one.
        var section: AppWorkspaceSection? {
            guard case let .section(section, _) = self else { return nil }
            return section
        }
    }

    var id: String {
        switch self {
        case .build: "build"
        case .whatsNew: "whatsNew"
        case .encryption: "encryption"
        case .reviewInformation: "reviewInformation"
        case .appCompliance: "appCompliance"
        case .ageRating: "ageRating"
        case .screenshots: "screenshots"
        }
    }

    /// Whether Submit stays off for it. App Compliance doesn't: Apple's API
    /// shows only some of its answers (none of China mainland's
    /// declarations), so Atlas can't tell it's missing in App Store
    /// Connect, and what's missing stops sales in those countries rather
    /// than App Review. It's still named everywhere else.
    var stopsSubmit: Bool {
        if case .appCompliance = self { return false }
        return true
    }

    /// How many answers or languages it waits on.
    var count: Int {
        switch self {
        case .build, .encryption, .reviewInformation, .screenshots: 1
        case let .whatsNew(missing): missing.count
        case let .appCompliance(toAnswer, toEnter, _): toAnswer > 0 ? toAnswer : toEnter
        case let .ageRating(unanswered): unanswered.count
        }
    }

    /// Where its fix is: the language without What's New, the App
    /// Information page with the question.
    var destination: Destination {
        switch self {
        case .build, .encryption: .submitSheet
        case let .whatsNew(missing): .section(.storePage, missing.first.map { .showLanguage($0.code) })
        case .reviewInformation: .section(.appInformation, .openAppInformationPage(.appReview))
        case .appCompliance: .section(.appInformation, .openAppInformationPage(.appCompliance))
        case .ageRating: .section(.appInformation, .openAppInformationPage(.ageRating))
        case let .screenshots(primary, displayType): .section(.screenshots, .showScreenshotsLanguage(primary.code, displayType: displayType))
        }
    }

    /// The Submit sheet's footer words, after "To submit, ": "add What’s
    /// New in Swedish", "answer 3 Age Rating questions".
    var phrase: String {
        switch self {
        case let .build(isOneReady):
            if isOneReady { String(localized: "choose a build") } else { String(localized: "upload a build from Xcode") }
        case let .whatsNew(missing):
            Self.whatsNewPhrase(missing)
        case .encryption:
            String(localized: "answer the encryption question")
        case .reviewInformation:
            String(localized: "complete the App Review information")
        case let .appCompliance(toAnswer, toEnter, _):
            Self.compliancePhrase(toAnswer: toAnswer, toEnter: toEnter)
        case let .ageRating(unanswered):
            if unanswered.count == 1 {
                String(localized: "answer 1 Age Rating question", comment: "kind:other · Submit footer, after “To submit,”")
            } else {
                String(localized: "answer \(unanswered.count) Age Rating questions", comment: "kind:other · Submit footer, after “To submit,”")
            }
        case let .screenshots(primary, .iPhone):
            String(localized: "add screenshots in \(primary.name)", comment: "kind:other · Submit footer, after “To submit,”")
        case let .screenshots(primary, display):
            String(
                localized: "add \(display.title) screenshots in \(primary.name)",
                comment: "kind:other · Submit footer, after “To submit,”: a device, then a language"
            )
        }
    }

    private static func whatsNewPhrase(_ missing: [StoreLocale]) -> String {
        guard let first = missing.first else { return "" }
        return missing.count == 1
            ? String(localized: "add What’s New in \(first.name)")
            : String(localized: "add What’s New in \(first.name) and \(missing.count - 1) more")
    }

    private static func compliancePhrase(toAnswer: Int, toEnter: Int) -> String {
        if toAnswer > 0 {
            return toAnswer == 1
                ? String(localized: "answer 1 App Compliance question", comment: "kind:other · Submit footer, after “To submit,”")
                : String(localized: "answer \(toAnswer) App Compliance questions", comment: "kind:other · Submit footer, after “To submit,”")
        }
        return toEnter == 1
            ? String(localized: "enter 1 App Compliance answer in App Store Connect", comment: "kind:other · Submit footer, after “To submit,”")
            : String(localized: "enter \(toEnter) App Compliance answers in App Store Connect", comment: "kind:other · Submit footer, after “To submit,”")
    }
}
