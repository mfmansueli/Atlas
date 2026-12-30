//
//  CampaignLinksReport.swift
//  Atlas
//

import Foundation

/// Analytics → Links: the links made in Atlas with what Apple's detailed
/// reports say about each, and the campaigns those reports name that were
/// made somewhere else.
struct CampaignLinksReport: Hashable, Sendable {
    var rows: [CampaignLinkRow] = []
    /// "Showing October…", when the daily files hold too few people.
    var insteadText: String?
    /// Links an assistant suggested, waiting for the person.
    var suggested = 0
    var hasProviderNumber = false

    var note: CampaignLinksNote? { CampaignLinksNote.make(rows) }

    /// The downloads of the links that have a number.
    var downloads: Int { rows.compactMap(\.numbers.downloads).reduce(0, +) }

    /// The strip's line: "Set up once", "1 link · no numbers yet",
    /// "4 links · 137 downloads".
    var summary: AnalyticsTabSummary {
        if suggested > 0 {
            return AnalyticsTabSummary(
                text: String(localized: "\(suggested) suggested", comment: "kind:card-summary · Analytics strip, Links: links an assistant suggested"), tone: .ai
            )
        }
        guard !rows.isEmpty else {
            return AnalyticsTabSummary(text: hasProviderNumber
                ? String(localized: "No links yet", comment: "kind:card-summary · Analytics strip, Links")
                : String(localized: "Set up once", comment: "kind:card-summary · Analytics strip, Links: the provider number is missing"))
        }
        let count = rows.count == 1
            ? String(localized: "1 link", comment: "kind:card-summary · Analytics strip, Links")
            : String(localized: "\(rows.count) links", comment: "kind:card-summary · Analytics strip, Links")
        let result = downloads == 0
            ? String(localized: "no numbers yet", comment: "kind:card-summary · Analytics strip, Links, after the count")
            : String(localized: "\(AnalyticsText.count(downloads)) downloads", comment: "kind:card-summary · Analytics strip, Links, after the count")
        return AnalyticsTabSummary(text: "\(count) · \(result)")
    }

    /// `campaigns` is Break It Down by campaign for the same days;
    /// `pages` the app's product pages, for the ones that were renamed and
    /// for links made elsewhere, whose page the reports only name.
    static func make(
        app: StoreApp, links: AppCampaignLinks, campaigns: BreakdownTable?, settled: AnalyticsDay?, provider: String?, pages: [CampaignLinkPage] = []
    ) -> CampaignLinksReport {
        let found = reportRows(campaigns)
        let made = links.links.map { link in
            let page = link.page.map { own in pages.first { $0.id == own.id } ?? own }
            return CampaignLinkRow(
                id: link.id, name: link.name, opens: page?.name ?? defaultPageTitle(app), pageID: page?.id, madeOn: link.madeOn,
                url: CampaignLinkAddress.url(appID: app.id, provider: provider, name: link.name, pageID: page?.id),
                numbers: .make(row: found[link.id], madeOn: link.madeOn, settled: settled)
            )
        }
        let own = Set(links.links.map(\.id)).union(links.hidden)
        let elsewhere = found.filter { !own.contains($0.key) }.map { key, row in
            let name = Self.name(row)
            let page = pages.first { $0.name == row.detail }
            let isDefault = row.detail == ProductPageNumbers.defaultPageName
            let url = isDefault || page != nil ? CampaignLinkAddress.url(appID: app.id, provider: provider, name: name, pageID: page?.id) : nil
            return CampaignLinkRow(
                id: key, name: name, opens: isDefault ? defaultPageTitle(app) : row.detail ?? "—", pageID: page?.id, madeOn: nil, url: url,
                numbers: .make(row: row, madeOn: nil, settled: settled)
            )
        }
        return CampaignLinksReport(
            rows: (made + elsewhere).sorted(by: CampaignLinkRow.isBefore), insteadText: campaigns?.insteadText, suggested: links.suggestions.count,
            hasProviderNumber: provider != nil
        )
    }

    /// "Lumen’s page": the app's own page, not a custom one.
    static func defaultPageTitle(_ app: StoreApp) -> String {
        String(localized: "\(app.name)’s page", comment: "kind:label · Campaign links: the app's default product page")
    }

    /// Apple's campaigns by link. Two that differ only in capitals are one
    /// link here, so the one with more downloads stands for both.
    private static func reportRows(_ campaigns: BreakdownTable?) -> [String: BreakdownRow] {
        Dictionary((campaigns?.rows ?? []).map { (CampaignLinkName.key(name($0)), $0) }) { first, second in
            (first.totals.downloads ?? 0) >= (second.totals.downloads ?? 0) ? first : second
        }
    }

    /// The name as it was typed: Apple's help doesn't say whether the
    /// reports keep the link's percent signs.
    private static func name(_ row: BreakdownRow) -> String {
        row.name.removingPercentEncoding ?? row.name
    }
}
