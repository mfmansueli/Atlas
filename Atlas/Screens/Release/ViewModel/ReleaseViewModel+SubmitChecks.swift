//
//  ReleaseViewModel+SubmitChecks.swift
//  Atlas
//

import Foundation

// The Submit sheet's checked lines, each from the shared facts
// (`SubmissionFacts`): what's there, what's missing, and what Atlas hasn't
// read yet, with the page that fixes it.
extension ReleaseViewModel {
    /// Screenshots, App Review information, Age Rating and App Compliance.
    var submitChecks: [SubmitCheck] {
        guard let facts = submissionFacts else { return [] }
        return [Self.screenshotsCheck(facts), Self.reviewCheck(facts), Self.ageRatingCheck(facts), Self.complianceCheck(facts)]
    }

    private static var notCheckedDetail: String {
        String(localized: "Not checked yet. Open it to see.", comment: "kind:description · a Submit sheet check Atlas hasn't read")
    }

    static func screenshotsCheck(_ facts: SubmissionFacts) -> SubmitCheck {
        let title = String(localized: "Screenshots")
        guard let screenshots = facts.screenshots else {
            return SubmitCheck(id: "screenshots", title: title, detail: notCheckedDetail, state: .notChecked, destination: .section(.screenshots, nil))
        }
        let blocker = SubmissionBlocker.screenshots(primary: screenshots.primary, displayType: screenshots.displayType)
        return SubmitCheck(
            id: "screenshots", title: title,
            detail: screenshots.hasAny
                ? String(localized: "In App Store Connect for \(screenshots.primary.name)", comment: "kind:description · a Submit sheet check")
                : String(localized: "None in \(screenshots.primary.name). App Review needs at least one set.", comment: "kind:description · a Submit sheet check"),
            state: screenshots.hasAny ? .ready : .missing, destination: blocker.destination
        )
    }

    static func reviewCheck(_ facts: SubmissionFacts) -> SubmitCheck {
        SubmitCheck(
            id: "reviewInformation", title: String(localized: "App Review information", comment: "kind:title · a Submit sheet check"),
            detail: facts.isReviewInformationComplete
                ? String(localized: "A contact, and the demo account if sign-in is required", comment: "kind:description · a Submit sheet check")
                : String(localized: "App Review needs a contact, and the demo account when sign-in is required"),
            state: facts.isReviewInformationComplete ? .ready : .missing, destination: SubmissionBlocker.reviewInformation.destination
        )
    }

    static func ageRatingCheck(_ facts: SubmissionFacts) -> SubmitCheck {
        let destination = SubmissionBlocker.ageRating(unanswered: []).destination
        let title = String(localized: "Age Rating")
        guard let unanswered = facts.unansweredAgeRating else {
            return SubmitCheck(id: "ageRating", title: title, detail: notCheckedDetail, state: .notChecked, destination: destination)
        }
        let detail = switch unanswered.count {
        case 0: String(localized: "Every question answered", comment: "kind:description · a Submit sheet check")
        case 1: String(localized: "1 question has no answer", comment: "kind:description · a Submit sheet check")
        default: String(localized: "\(unanswered.count) questions have no answer", comment: "kind:description · a Submit sheet check")
        }
        return SubmitCheck(id: "ageRating", title: title, detail: detail, state: unanswered.isEmpty ? .ready : .missing, destination: destination)
    }

    static func complianceCheck(_ facts: SubmissionFacts) -> SubmitCheck {
        let destination = SubmissionBlocker.appCompliance(toAnswer: 0, toEnter: 0).destination
        let title = String(localized: "App Compliance")
        guard let compliance = facts.compliance else {
            return SubmitCheck(id: "appCompliance", title: title, detail: notCheckedDetail, state: .notChecked, destination: destination)
        }
        let isReady = compliance.toAnswer + compliance.toEnter == 0
        return SubmitCheck(
            id: "appCompliance", title: title, detail: complianceDetail(compliance), state: isReady ? .ready : .missing, destination: destination
        )
    }

    private static func complianceDetail(_ compliance: SubmissionFacts.ComplianceCounts) -> String {
        if compliance.toAnswer > 0 {
            return compliance.toAnswer == 1
                ? String(localized: "1 answer needed to sell in some countries", comment: "kind:description · a Submit sheet check")
                : String(localized: "\(compliance.toAnswer) answers needed to sell in some countries", comment: "kind:description · a Submit sheet check")
        }
        switch compliance.toEnter {
        case 0: return String(localized: "Nothing needed where it sells", comment: "kind:description · a Submit sheet check")
        case 1: return String(localized: "1 answer to enter in App Store Connect", comment: "kind:description · a Submit sheet check")
        default: return String(localized: "\(compliance.toEnter) answers to enter in App Store Connect", comment: "kind:description · a Submit sheet check")
        }
    }
}
