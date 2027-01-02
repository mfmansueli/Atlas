//
//  SampleProductPageFacts.swift
//  Atlas
//

import Foundation

/// Lumen's numbers by product page, made from the app's own numbers of the
/// same day: a page is a part of the app, so the pages never add up to
/// more. The custom pages and the links to Prompts take their part, the
/// default page has the rest, and a download straight from the results
/// opened no page.
enum SampleProductPageFacts {
    /// A custom page's part of the app's impressions, of its page views and
    /// of the downloads that came from a page.
    private struct Page {
        var name: String
        var impressions: Double
        var views: Double
        var downloads: Double
    }

    /// A link to the Prompts page, with its page views a day.
    private struct Link {
        var source = "Web Referrer"
        var referrer: String
        var campaign: String?
        var views: Double
    }

    private static let pages = [
        Page(name: "Prompts", impressions: 0.08, views: 0.05, downloads: 0.05),
        Page(name: "Mood tracking", impressions: 0.07, views: 0.085, downloads: 0.07),
        Page(name: "Sleep & wind-down", impressions: 0.03, views: 0.03, downloads: 0.03),
    ]

    /// Where the Prompts page's link is used: a campaign, a site, and a
    /// template in Notion.
    private static let links = [
        Link(referrer: "instagram.com", campaign: "spring_ig", views: 14),
        Link(referrer: "reddit.com", views: 6),
        Link(source: "App Referrer", referrer: "Notion", campaign: "notion_tpl", views: 4),
    ]

    /// What Apple's reports call the page of a download straight from the
    /// results.
    static let noPage = "No page"

    /// The pages of every day in `app`, the app's own facts.
    static func facts(from app: [EngagementFact]) -> [EngagementFact] {
        // Apart from the app's numbers, which stay as they are.
        var random = SampleAnalyticsRandom(seed: 23)
        let days = Dictionary(grouping: app, by: \.day)
        var facts: [EngagementFact] = []
        for day in days.keys.sorted(by: >) {
            facts += pages(on: day, of: days[day] ?? [], random: &random)
        }
        return facts
    }

    private static func pages(on day: AnalyticsDay, of app: [EngagementFact], random: inout SampleAnalyticsRandom) -> [EngagementFact] {
        func fact(_ page: String, source: String = "", referrer: String? = nil, campaign: String? = nil) -> EngagementFact {
            EngagementFact(day: day, territory: "", source: source, device: "", page: page, referrer: referrer, campaign: campaign)
        }
        var total = fact(ProductPageNumbers.defaultPageName)
        app.forEach { total.add($0) }
        var direct = fact(noPage)
        direct.downloads = total.downloadsWithoutPage
        direct.downloadsWithoutPage = total.downloadsWithoutPage
        total.downloads -= total.downloadsWithoutPage
        total.downloadsWithoutPage = 0

        var custom: [EngagementFact] = []
        for page in pages {
            var part = fact(page.name)
            part.impressions = random.count(Double(total.impressions) * page.impressions)
            part.pageViews = random.count(Double(total.pageViews) * page.views)
            part.downloads = random.count(Double(total.downloads) * page.downloads)
            custom.append(part)
        }
        for link in links {
            var part = fact("Prompts", source: link.source, referrer: link.referrer, campaign: link.campaign)
            part.pageViews = random.count(link.views)
            part.downloads = random.count(link.views * 0.3)
            custom.append(part)
        }
        for part in custom {
            total.impressions -= part.impressions
            total.pageViews -= part.pageViews
            total.downloads -= part.downloads
        }
        return ([total, direct] + custom).filter(\.hasCounts)
    }
}
