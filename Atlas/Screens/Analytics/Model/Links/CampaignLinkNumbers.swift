//
//  CampaignLinkNumbers.swift
//  Atlas
//

import Foundation

/// What Apple's detailed reports say about one campaign link over the days
/// shown. Apple shows a campaign from 5 first-time downloads and leaves
/// smaller groups out, so a link without a number is never "0".
enum CampaignLinkNumbers: Hashable, Sendable {
    /// First-time downloads within a day of using the link, the page views
    /// it brought, and downloads per page view.
    case counted(downloads: Int, pageViews: Int, rate: AnalyticsRate)
    /// Too few downloads for Apple to show; page views when it gave them.
    case tooFew(pageViews: Int?)
    /// Made after the newest day Apple has finished.
    case waiting

    var downloads: Int? {
        if case let .counted(downloads, _, _) = self { return downloads }
        return nil
    }

    var pageViews: Int? {
        switch self {
        case let .counted(_, pageViews, _): pageViews
        case let .tooFew(pageViews): pageViews
        case .waiting: nil
        }
    }

    /// The Downloads column: "84" or "—".
    var text: String {
        downloads.map(AnalyticsText.count) ?? "—"
    }

    /// Under the dash: why there's no number.
    var reason: String? {
        switch self {
        case .counted: nil
        case .tooFew: String(localized: "Fewer than 5", comment: "kind:status · Analytics, Links, Downloads column")
        case .waiting: String(localized: "Waiting for numbers", comment: "kind:status · Analytics, Links, Downloads column")
        }
    }

    /// The tooltip: what the number is made of, or what Apple leaves out.
    var detail: String {
        switch self {
        case let .counted(downloads, pageViews, rate):
            let counts = String(
                localized: "\(AnalyticsText.count(downloads)) first downloads, \(AnalyticsText.count(pageViews)) page views.",
                comment: "kind:tooltip · Analytics, Links"
            )
            let noise = String(localized: "Apple changes small numbers by about 2.", comment: "kind:tooltip · Analytics, Links")
            return [counts, rate.measured == nil ? nil : rate.detail(), noise].compactMap(\.self).joined(separator: " ")
        case .tooFew:
            return String(
                localized: "Apple leaves out groups under 5, so a few downloads a day can be missing here.", comment: "kind:tooltip · Analytics, Links"
            )
        case .waiting:
            return CampaignLinksNote.tooEarly.text
        }
    }

    /// VoiceOver: "84 downloads", "No number yet: Fewer than 5".
    var spoken: String {
        guard let downloads else {
            return String(localized: "No number yet: \(reason ?? "")", comment: "kind:accessibility-value · Analytics, Links")
        }
        return downloads == 1
            ? String(localized: "1 download", comment: "kind:accessibility-value · Analytics, Links")
            : String(localized: "\(AnalyticsText.count(downloads)) downloads", comment: "kind:accessibility-value · Analytics, Links")
    }

    /// `row` is the campaign's in Apple's reports, when it has one;
    /// `settled` the newest day Apple has finished.
    static func make(row: BreakdownRow?, madeOn: Date?, settled: AnalyticsDay?) -> CampaignLinkNumbers {
        let downloads = row?.totals.downloads ?? 0
        let pageViews = row?.totals.pageViews ?? 0
        if let row, downloads >= AnalyticsTabAvailability.minimumPeople {
            return .counted(downloads: downloads, pageViews: pageViews, rate: row.downloadRate)
        }
        if row == nil, isRecent(madeOn, settled: settled) { return .waiting }
        return .tooFew(pageViews: pageViews > 0 ? pageViews : nil)
    }

    private static func isRecent(_ madeOn: Date?, settled: AnalyticsDay?) -> Bool {
        guard let settled else { return true }
        guard let madeOn else { return false }
        return AnalyticsDay(madeOn) > settled
    }
}
