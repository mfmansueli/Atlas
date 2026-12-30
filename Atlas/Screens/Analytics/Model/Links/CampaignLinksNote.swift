//
//  CampaignLinksNote.swift
//  Atlas
//

import Foundation

/// The grey note under the links: why some, or all, have no number yet.
struct CampaignLinksNote: Hashable, Sendable {
    var title: String
    var text: String

    static let tooEarly = CampaignLinksNote(
        title: String(localized: "Too early for numbers", comment: "kind:title · Analytics, Links"),
        text: String(
            localized: "Apple shows them from 5 first downloads, and usually a day after the first one.", comment: "kind:description · Analytics, Links"
        )
    )

    /// nil when every link has a number.
    static func make(_ rows: [CampaignLinkRow]) -> CampaignLinksNote? {
        let without = rows.filter { $0.numbers.downloads == nil }
        guard let first = without.first else { return nil }
        if without.count == rows.count, without.contains(where: { $0.numbers == .waiting }) { return tooEarly }
        guard without.count > 1 else {
            return CampaignLinksNote(
                title: String(localized: "\(first.name) has no number yet", comment: "kind:title · Analytics, Links"),
                text: String(localized: "Apple shows one from 5 first downloads.", comment: "kind:description · Analytics, Links")
            )
        }
        return CampaignLinksNote(
            title: String(localized: "\(without.count) links have no number yet", comment: "kind:title · Analytics, Links"),
            text: String(localized: "Apple shows one from 5 first downloads.", comment: "kind:description · Analytics, Links")
        )
    }
}
