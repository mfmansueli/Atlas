//
//  SampleReportsStory+SampleApp.swift
//  Atlas
//

import Foundation

extension SampleReportsStory {
    /// A page's or campaign's part of the trials and of their ends, and how
    /// many of its installs are deleted within 30 days.
    private struct Part {
        var page: String
        var campaign: String?
        var trials: Double
        var converted: Double
        var lapsed: Double
        var deleted = 0.12
    }

    /// Everyone else came through the default page.
    private static let parts = [
        Part(page: "Prompts", campaign: "spring_ig", trials: 0.05, converted: 0.05, lapsed: 0.05),
        Part(page: "Prompts", trials: 0.07, converted: 0.07, lapsed: 0.07),
        Part(page: "Mood tracking", trials: 0.06, converted: 0.03, lapsed: 0.08, deleted: 0.25),
        Part(page: "Sleep & wind-down", trials: 0.025, converted: 0.025, lapsed: 0.025),
        Part(page: SampleProductPageFacts.noPage, trials: 0.22, converted: 0.22, lapsed: 0.22),
    ]

    /// Who shares analytics with developers, the only people Apple's
    /// installs, deletions and crashes count.
    private static let sharing = 0.6

    static func sampleApp(archive: EngagementArchive, sales: SalesArchive) -> SampleReportsStory {
        let window = window
        let events = sales.events.filter { $0.appID == SampleApps.AppID.lumen && window.contains($0.day) }
        func count(_ matching: (SubscriptionEventFact) -> Bool) -> Int { events.filter(matching).reduce(0) { $0 + $1.quantity } }
        func canceled(_ reason: String) -> Int { count { $0.kind == .cancellation && $0.paidPeriods > 0 && $0.reason == reason } }
        let lost = canceled("Billing Issue")
        return SampleReportsStory(
            versions: Versions(
                latest: SampleFacts.liveVersion, previous: SampleFacts.previousVersion, released: AnalyticsDay(SampleReviewsData.releaseDay)
            ),
            plans: plans(sales),
            pages: pages(
                archive.pageFacts.filter { window.contains($0.day) },
                trials: count { $0.kind == .trialStart }, converted: count { $0.kind == .paidFromTrial },
                lapsed: count { $0.kind == .cancellation && $0.paidPeriods == 0 }
            ),
            offers: [
                Offer(
                    type: "Offer Code", startsAs: "Offer Code Starts", name: SampleOffers.name(.offerCode), duration: "1 Month",
                    source: "Web Referrer", started: 60, paid: 4
                ),
                Offer(type: "Win-back Offer", name: SampleOffers.name(.winBack), duration: "3 Months", started: 45, paid: 18),
                Offer(type: "Promotional Offer", name: SampleOffers.name(.promotional), duration: "1 Year", started: 30, paid: 0, lastDays: 3),
            ],
            // Apple keeps trying for 60 days: one in three pays again.
            billing: Billing(failed: lost + lost / 2, recovered: lost / 2, lost: lost),
            canceled: [("Turned off auto-renew", canceled("Canceled")), ("Other", canceled("Other"))],
            messages: [
                Message(
                    id: RetentionSampleData.messageID, name: RetentionSampleData.name, type: "Text message", opened: 312, stayed: 66,
                    saves: [0, 49, 17]
                ),
                Message(type: "No Message", opened: 100, stayed: 10, saves: [0, 10, 0]),
            ]
        )
    }

    /// Active paid subscriptions on the newest day of the sales; about one
    /// in seven turned renewal off.
    private static func plans(_ sales: SalesArchive) -> [Plan] {
        let day = sales.active.map(\.day).max()
        return [(SampleFacts.annual, 0.62), (SampleFacts.monthly, 0.38)].map { name, share in
            let paid = sales.active.filter { $0.day == day && $0.subscription == name }.reduce(0) { $0 + $1.paid }
            return Plan(name: name, share: share, renewing: paid - paid / 7, ending: paid / 7)
        }
    }

    private static func pages(_ facts: [EngagementFact], trials: Int, converted: Int, lapsed: Int) -> [Page] {
        func installs(_ page: String, campaign: String? = nil) -> Int {
            let downloads = facts.filter { $0.page == page && $0.campaign == campaign }.reduce(0) { $0 + $1.downloads }
            return Int(Double(downloads) * sharing)
        }
        var own = Page(trials: trials, converted: converted, lapsed: lapsed, installs: installs(ProductPageNumbers.defaultPageName))
        own.deletions = Int(Double(own.installs) * 0.12)
        let others = parts.map { part in
            let isPage = part.page != SampleProductPageFacts.noPage
            var page = Page(
                name: isPage ? part.page : "", pageType: isPage ? "Product page" : part.page, campaign: part.campaign ?? "",
                trials: Int(Double(trials) * part.trials), converted: Int(Double(converted) * part.converted),
                lapsed: Int(Double(lapsed) * part.lapsed), installs: installs(part.page, campaign: part.campaign)
            )
            page.deletions = Int(Double(page.installs) * part.deleted)
            return page
        }
        for page in others {
            own.trials -= page.trials
            own.converted -= page.converted
            own.lapsed -= page.lapsed
        }
        return [own] + others
    }

    /// The offers the reports name, in the sales as well: both count the
    /// same subscribers.
    func addOffers(to sales: inout SalesArchive) {
        for offer in offers {
            let period = offer.period
            for (kind, total) in [(SubscriptionEventKind.offerStart, offer.started), (.paidFromOffer, offer.paid)] {
                let span = kind == .offerStart ? period : Self.window
                for (day, quantity) in SampleReportsData.spread(total, over: span) where quantity > 0 {
                    sales.events.append(SubscriptionEventFact(
                        day: day, appID: SampleApps.AppID.lumen, kind: kind, subscription: SampleFacts.annual, territory: "US", device: "iPhone",
                        offerType: offer.type, paidPeriods: kind == .paidFromOffer ? 1 : 0, quantity: quantity
                    ))
                }
            }
        }
    }
}

extension SampleReportsStory.Offer {
    /// The days it started on.
    var period: AnalyticsPeriod {
        lastDays.map { AnalyticsPeriod(ending: SampleAnalyticsData.through, length: $0) } ?? SampleReportsStory.window
    }
}
