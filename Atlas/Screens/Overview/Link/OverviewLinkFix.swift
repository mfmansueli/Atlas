//
//  OverviewLinkFix.swift
//  Atlas
//

import Foundation

/// A link App Review can't open, and the languages that use it.
struct OverviewLinkFix: Identifiable, Hashable, Sendable {
    /// The risk it came from.
    var id: String
    var field: ListingField
    var url: String
    var locales: [String]

    /// Nil when the risk isn't a broken link in one of the store's link
    /// fields: a link inside a description is fixed in the text.
    init?(_ risk: ReviewRisk) {
        let prefix = "\(ReviewRiskCheckID.links.rawValue):broken."
        guard risk.id.hasPrefix(prefix), let field = risk.fix.arguments["field"].flatMap(ListingField.init(rawValue:)),
              [.privacyPolicyURL, .supportURL, .marketingURL].contains(field) else { return nil }
        id = risk.id
        self.field = field
        url = String(risk.id.dropFirst(prefix.count))
        locales = ReviewRiskNextUpSource.locales(of: risk)
    }

    /// "The Privacy Policy link doesn’t open".
    var brokenTitle: String {
        switch field {
        case .privacyPolicyURL: String(localized: "The Privacy Policy link doesn’t open", comment: "kind:title · an Overview row")
        case .supportURL: String(localized: "The Support link doesn’t open", comment: "kind:title · an Overview row")
        default: String(localized: "The Marketing link doesn’t open", comment: "kind:title · an Overview row")
        }
    }

    /// "The Privacy Policy link opens", once it was fixed here.
    var fixedTitle: String {
        switch field {
        case .privacyPolicyURL: String(localized: "The Privacy Policy link opens", comment: "kind:title · an Overview row, done")
        case .supportURL: String(localized: "The Support link opens", comment: "kind:title · an Overview row, done")
        default: String(localized: "The Marketing link opens", comment: "kind:title · an Overview row, done")
        }
    }

    /// The sheet's title: "Fix the Privacy Policy link".
    var sheetTitle: String {
        switch field {
        case .privacyPolicyURL: String(localized: "Fix the Privacy Policy link", comment: "kind:sheet-title")
        case .supportURL: String(localized: "Fix the Support link", comment: "kind:sheet-title")
        default: String(localized: "Fix the Marketing link", comment: "kind:sheet-title")
        }
    }

    /// The row right after Save Link.
    var fixedRow: OverviewRowContent {
        .done(id: "risk.\(id)", title: fixedTitle, line: String(localized: "Checked just now", comment: "kind:done-state · an Overview row, a link"))
    }
}
