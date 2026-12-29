//
//  OverviewComplianceText.swift
//  Atlas
//

import Foundation

/// App Compliance's questions in plain words, for the ones a Yes or a No
/// answers. The others keep Apple's name: App Information asks those.
struct OverviewComplianceText {
    var appName: String

    func text(_ rule: ComplianceRule) -> String {
        switch rule {
        case .traderStatus:
            String(localized: "Do you sell \(appName) as a business in the EU?", comment: "kind:title · one of Apple’s questions, in plain words")
        case .medicalDevice:
            String(localized: "Is \(appName) a regulated medical device?", comment: "kind:title · one of Apple’s questions, in plain words")
        default:
            rule.name
        }
    }

    func explanation(_ rule: ComplianceRule) -> String {
        switch rule {
        case .traderStatus:
            String(
                localized: "EU law calls this being a trader. If you’re not sure, check with your accountant.",
                comment: "kind:description · one of Apple’s questions, what it covers"
            )
        case .medicalDevice:
            String(
                localized: "One a health authority approved or registered. Apple calls this Regulated Medical Devices.",
                comment: "kind:description · one of Apple’s questions, what it covers"
            )
        default:
            rule.title
        }
    }

    func yesTitle(_ rule: ComplianceRule) -> String {
        rule == .traderStatus
            ? String(localized: "Yes, I’m a trader", comment: "kind:button · an answer to one of Apple’s questions")
            : AgeRatingAnswer.affirmative.title
    }

    func yesDetail(_ rule: ComplianceRule) -> String? {
        guard rule == .traderStatus else { return nil }
        return String(
            localized: "Your address, phone and email show on \(appName)’s page in the EU", comment: "kind:description · what an answer to Apple means"
        )
    }

    func yesNote(_ rule: ComplianceRule) -> String? {
        guard rule == .traderStatus else { return nil }
        return String(localized: "You add those details in App Information.", comment: "kind:description · what an answer to Apple changes")
    }

    func noTitle(_ rule: ComplianceRule) -> String {
        rule == .traderStatus
            ? String(localized: "No, I’m not a trader", comment: "kind:button · an answer to one of Apple’s questions")
            : AgeRatingAnswer.negative.title
    }

    func noDetail(_ rule: ComplianceRule) -> String? {
        guard rule == .traderStatus else { return nil }
        return String(localized: "No contact details are shown", comment: "kind:description · what an answer to Apple means")
    }
}
