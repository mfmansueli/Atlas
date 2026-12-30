//
//  DebugCampaignLinksData.swift
//  Atlas
//

#if DEBUG
import Foundation

/// Board 109's sample links for Lumen Journal: the board's four links with
/// their downloads over 28 days, and two campaigns made in App Store
/// Connect that only the reports know.
enum DebugCampaignLinksData {
    typealias Data = SampleAnalyticsData

    static let account = CampaignLinkAccount(id: DebugFixtures.issuerID, name: DebugFixtures.northpier.name)
    static let provider = "118834"
    static let diary = CampaignLinkPage(id: SampleProductPagesData.PageID.privateDiaryPushed, name: "Private diary")

    /// One campaign of the reports: page views and downloads per 28 days.
    private struct Campaign {
        var name: String
        var page = "Default product page"
        var pageViews: Int
        var downloads: Int
    }

    static var links: [CampaignLink] {
        [
            CampaignLink(name: "Newsletter December", page: nil, madeOn: Data.date(month: 9, day: 14)),
            CampaignLink(name: "Instagram bio", page: diary, madeOn: Data.date(month: 9, day: 2)),
            CampaignLink(name: "Launch post", page: nil, madeOn: Data.date(month: 10, day: 5)),
            CampaignLink(name: "Podcast", page: diary, madeOn: Data.date(month: 10, day: 20)),
        ]
    }

    /// The link made a moment ago, before Apple has any day of it.
    static var newLinks: [CampaignLink] {
        [CampaignLink(name: "Newsletter December", page: nil, madeOn: Data.today)]
    }

    static var suggestions: [CampaignLinkSuggestion] {
        [
            CampaignLinkSuggestion(
                name: "Reddit AMA", page: diary, why: "34 people a week come from reddit.com, and no link counts them.", client: "Claude Code",
                layers: SuggestionLayers(details: "Break It Down by referrer, last 28 days: reddit.com brought 134 page views and 38 first downloads.")
            ),
        ]
    }

    static func file(links: [CampaignLink] = [], suggestions: [CampaignLinkSuggestion] = [], provider: String? = provider) -> CampaignLinksFile {
        var file = CampaignLinksFile()
        file.providers[account.id] = provider
        file.apps[DebugFixtures.AppID.lumen] = AppCampaignLinks(appName: "Lumen Journal", links: links, suggestions: suggestions)
        return file
    }

    /// Lumen's numbers with the board's campaigns, or with the ones made
    /// elsewhere, or with none.
    @MainActor
    static func store(_ campaigns: CampaignLinksDebugSetup.Campaigns) -> AnalyticsStore {
        let store = Data.store()
        store.load(
            appID: DebugFixtures.AppID.lumen,
            record: AnalyticsAppRecord(askedOn: Data.date(month: 5, day: 10), lastChecked: Data.today, announcedArrival: true),
            archive: archive(campaigns), reports: SampleReportsData.lumen, gracePeriod: SampleReportsData.lumenGracePeriod
        )
        return store
    }

    private static func archive(_ kind: CampaignLinksDebugSetup.Campaigns) -> EngagementArchive {
        var archive = Data.lumenArchive
        archive.pageFacts.removeAll { $0.campaign != nil }
        let campaigns: [Campaign] = switch kind {
        case .board:
            [
                Campaign(name: "Newsletter December", pageViews: 1204, downloads: 84),
                Campaign(name: "Instagram bio", page: "Private diary", pageViews: 512, downloads: 41),
                Campaign(name: "Launch post", pageViews: 236, downloads: 12),
            ]
        case .elsewhere:
            [Campaign(name: "spring_ig", page: "Prompts", pageViews: 396, downloads: 118), Campaign(name: "tiktok_launch", pageViews: 940, downloads: 57)]
        case .none:
            []
        }
        // The same 28 days again and again, so any 28 days add up to them.
        for campaign in campaigns {
            for back in 0..<112 {
                let step = back % 28
                var fact = EngagementFact(
                    day: Data.through.adding(-back), territory: "", source: "Web Referrer", device: "", page: campaign.page, campaign: campaign.name
                )
                fact.pageViews = share(campaign.pageViews, step)
                fact.downloads = share(campaign.downloads, step)
                if fact.hasCounts { archive.pageFacts.append(fact) }
            }
        }
        return archive
    }

    private static func share(_ total: Int, _ step: Int) -> Int {
        total * (step + 1) / 28 - total * step / 28
    }
}
#endif
