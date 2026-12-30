//
//  CampaignLinkRow.swift
//  Atlas
//

import Foundation

/// One line of Analytics → Links: a link made in Atlas, or one Apple's
/// reports name that was made elsewhere.
struct CampaignLinkRow: Identifiable, Hashable, Sendable {
    var id: String
    var name: String
    /// "Lumen’s page", "Private diary", or "—" when the reports don't say.
    var opens: String
    /// The product page's ID, for the assistant; nil for the app's page or
    /// one that isn't known.
    var pageID: CampaignLinkPage.ID?
    /// nil for a link found in Apple's reports.
    var madeOn: Date?
    /// nil without a provider number, or when Atlas can't tell which page
    /// a link made elsewhere opens.
    var url: URL?
    var numbers: CampaignLinkNumbers

    var isMadeInAtlas: Bool { madeOn != nil }

    /// Under the name: where the link was made when that wasn't here, the
    /// page views it brought and how many of them became a download.
    var caption: String? {
        var parts: [String] = []
        if !isMadeInAtlas { parts.append(String(localized: "Not made in Atlas", comment: "kind:caption · Analytics, Links")) }
        if let pageViews = numbers.pageViews {
            parts.append(pageViews == 1
                ? String(localized: "1 page view", comment: "kind:caption · Analytics, Links")
                : String(localized: "\(AnalyticsText.count(pageViews)) page views", comment: "kind:caption · Analytics, Links"))
        }
        if case let .counted(_, _, rate) = numbers, rate.measured != nil {
            parts.append(String(localized: "\(rate.text) downloaded", comment: "kind:caption · Analytics, Links: the share of page views that became a download"))
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    /// The name's tooltip: the day it was made, or where it comes from.
    var origin: String {
        guard let madeOn else {
            return String(localized: "Found in Apple’s reports. It was made somewhere else.", comment: "kind:tooltip · Analytics, Links")
        }
        return String(localized: "Made on \(AnalyticsText.day(madeOn))", comment: "kind:tooltip · Analytics, Links")
    }

    /// Everything the row says, for VoiceOver.
    var spoken: String {
        let place = String(localized: "opens \(opens)", comment: "kind:accessibility-label · Analytics, Links: the page a link opens")
        return [name, place, numbers.spoken, caption].compactMap(\.self).joined(separator: ", ")
    }

    /// Most downloads first; without a number, most page views, then the
    /// newest.
    static func isBefore(_ lhs: CampaignLinkRow, _ rhs: CampaignLinkRow) -> Bool {
        let left = (lhs.numbers.downloads ?? -1, lhs.numbers.pageViews ?? -1, lhs.madeOn ?? .distantPast)
        let right = (rhs.numbers.downloads ?? -1, rhs.numbers.pageViews ?? -1, rhs.madeOn ?? .distantPast)
        return left == right ? lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending : left > right
    }
}
