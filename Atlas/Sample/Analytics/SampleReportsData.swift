//
//  SampleReportsData.swift
//  Atlas
//

import Foundation

/// Apple's newer reports for the sample apps, as boards 59–62 show them:
/// Lumen with a month of retention, subscribers by page, a crashing newest
/// version and deletions, told by a `SampleReportsStory`; Quiet Timer with
/// too few people at the cancel screen; Parcel Pal with the reports sent
/// empty; Tempo still being prepared.
enum SampleReportsData {
    typealias Data = SampleAnalyticsData

    /// Newest day in the reports (Nov 9): retention is complete through Nov 5.
    static var last: AnalyticsDay { Data.through }

    // MARK: - Lumen

    /// As the boards show it; the Sample App's is `reports(.sampleApp(…))`.
    static var lumen: ReportsArchive { reports(.boards) }

    static func reports(_ story: SampleReportsStory) -> ReportsArchive {
        var builder = Builder()
        retention(story, into: &builder)
        subscriptions(story, into: &builder)
        states(story, into: &builder)
        stability(story, into: &builder)
        afterDownload(story, into: &builder)
        return builder.archive(firstChecked: Data.date(month: 11, day: 1))
    }

    static let lumenGracePeriod = GracePeriodSetting(id: "grace-lumen", isOn: false, duration: nil)

    /// Lumen's crashes with no App Sessions rows: Stability shows the
    /// counts, with no rate (`an-stab-counts`).
    static var lumenCrashesOnly: ReportsArchive {
        var builder = Builder()
        stability(.boards, into: &builder, sessions: false)
        return builder.archive(firstChecked: Data.date(month: 11, day: 1))
    }

    /// Retention Messaging: 412 opened in the 28 days through Nov 5.
    private static func retention(_ story: SampleReportsStory, into builder: inout Builder) {
        let window = AnalyticsPeriod(ending: last.adding(-4), length: 28)
        let before = window.previous
        let arriving = AnalyticsPeriod(first: last.adding(-3), last: last)
        for message in story.messages {
            let (opened, stayed, saves) = (message.opened, message.stayed, message.saves)
            for (subscription, share) in [(SampleFacts.monthly, 0.7), (SampleFacts.annual, 0.3)] {
                func row(_ event: String, _ saveType: String, _ total: Int, _ period: AnalyticsPeriod) {
                    for (day, count) in spread(Int((Double(total) * share).rounded()), over: period) where count > 0 {
                        builder.add(.retention, day: day, values: [
                            event, subscription, message.type, message.name, message.id, message.offer, "", saveType, "iPhone", "US",
                        ], counts: [count])
                    }
                }
                row("Page views", "", opened, window)
                row("Cancels", "", opened - stayed, window)
                row("Saves", "Redeem offer", saves[0], window)
                row("Saves", "Don’t cancel", saves[1], window)
                row("Saves", "Switch plan", saves[2], window)
                // The month before: a little lower.
                row("Page views", "", opened, before)
                row("Cancels", "", opened - stayed * 8 / 10, before)
                // Still arriving.
                row("Page views", "", opened / 7, arriving)
                row("Cancels", "", (opened - stayed) / 9, arriving)
            }
        }
    }

    /// Subscription events for the 28 days through Nov 9.
    private static func subscriptions(_ story: SampleReportsStory, into builder: inout Builder) {
        func event(
            _ grouping: String, _ subType: String, offerType: String = "", offer: String = "", duration: String = "", plan: String = "",
            reason: String = "", page: SampleReportsStory.Page = .init(), source: String = "App Store Search", campaign: String = "", _ total: Int,
            period: AnalyticsPeriod = SampleReportsStory.window
        ) {
            for (subscription, part) in split(total, over: story.plans) {
                for (day, count) in spread(part, over: period) where count > 0 {
                    builder.add(.subscriptionEvents, day: day, values: [
                        grouping, subType, subscription, offerType, offer, duration, plan, reason, source, "",
                        campaign.isEmpty ? page.campaign : campaign, page.pageType, page.name, "iPhone", "US",
                    ], counts: [count])
                }
            }
        }
        // Trials and paid, by page.
        let trial = "1 week free"
        for page in story.pages {
            event("Offer Starts", "Free Trial Starts", offerType: "Free Trial", offer: trial, duration: "1 Week", page: page, page.trials)
            event("Paid Subscriptions from Offers", "Full Price from Free Trial", offerType: "Free Trial", offer: trial, page: page, page.converted)
            event("Voluntary Churn", "Voluntary Churn from Free Trials", reason: "Turned off auto-renew", page: page, page.lapsed)
        }
        event("Paid Subscription Starts", "Full Price Subscription Starts", story.paidStarts)
        for offer in story.offers {
            event(
                "Offer Starts", offer.startsAs, offerType: offer.type, offer: offer.name, duration: offer.duration, source: offer.source,
                campaign: offer.campaign, offer.started, period: offer.period
            )
            event(
                "Paid Subscriptions from Offers", "Full Price from Paid Offer", offerType: offer.type, offer: offer.name, campaign: offer.campaign,
                offer.paid
            )
        }
        // Billing.
        event("Entered Billing Issue", "Entered Billing Retry from Paid", story.billing.failed)
        event("Recoveries from Billing Issue", "Paid Recoveries from Billing Retry", story.billing.recovered)
        event("Involuntary Churn", "Involuntary Churn from Paid", reason: "Billing Issue", story.billing.lost)
        for (reason, count) in story.canceled {
            event("Voluntary Churn", "Voluntary Churn from Paid", reason: reason, count)
        }
        // Plan changes.
        event("Exits", "Plan Changes", plan: "Upgrade", 22)
        event("Exits", "Plan Changes", plan: "Downgrade", 9)
        event("Exits", "Plan Changes", plan: "Crossgrade", 4)
    }

    /// The newest day's subscriptions: 31 that Apple is still charging
    /// again, and the active ones by whether they renew.
    private static func states(_ story: SampleReportsStory, into builder: inout Builder) {
        func state(_ grouping: String, _ subType: String, _ plan: String, renew: [String] = [], _ count: Int) {
            builder.add(.subscriptionStates, day: last, values: [grouping, subType, plan, "", "", "", "", "", ""] + renew, counts: [count])
        }
        for (plan, count) in split(31, over: story.plans) {
            state("Billing issue", "Billing retry", plan, count)
            state("Billing issue", "Grace period", plan, 0)
        }
        for plan in story.plans {
            state("Paid plans", "Full price", plan.name, renew: ["Auto-renew on"], plan.renewing)
            state("Paid plans", "Full price", plan.name, renew: ["Auto-renew off"], plan.ending)
        }
    }

    /// The newest version against the one before, released in phases: it
    /// crashes about 3× as often, most on iPad.
    private static func stability(_ story: SampleReportsStory, into builder: inout Builder, sessions hasSessions: Bool = true) {
        let versions = story.versions
        for back in 0..<40 {
            let day = last.adding(-back)
            let newShare = day >= versions.released ? min(0.6, Double(day.number - versions.released.number + 1) * 0.07) : 0
            for (device, deviceShare, newRate, oldRate) in [("iPhone", 0.85, 3.6, 1.3), ("iPad", 0.15, 8.4, 1.4)] {
                let sessions = 3400.0 * deviceShare
                for (version, count, length, rate) in [
                    (versions.previous, Int(sessions * (1 - newShare)), 240, oldRate), (versions.latest, Int(sessions * newShare), 230, newRate),
                ] where count > 0 {
                    if hasSessions {
                        builder.add(.sessions, day: day, values: [version, device, "App Store Search", "", "", "", "", "US"], counts: [
                            count, count * length, count / 3,
                        ])
                    }
                    builder.add(.crashes, day: day, values: [version, device], counts: [Int((Double(count) * rate / 1000).rounded()), 0])
                }
            }
        }
    }

    /// Installs and deletions by page: Mood tracking's are deleted twice as often.
    private static func afterDownload(_ story: SampleReportsStory, into builder: inout Builder) {
        let window = SampleReportsStory.window
        for page in story.pages {
            for (event, kind, total, recent) in [("Install", "First-time download", page.installs, ""), ("Delete", "", page.deletions, "1")] {
                for (day, count) in spread(total, over: window) where count > 0 {
                    builder.add(.installs, day: day, values: [
                        event, kind, story.versions.current(on: day), "iPhone", "App Store Search", "", page.campaign, page.pageType, page.name, recent, "US",
                    ], counts: [count, count])
                }
            }
        }
        for (day, count) in spread(62, over: window) where count > 0 {
            builder.add(.widgets, day: day, values: ["iPhone", "US"], counts: [count, count])
        }
        for (engagement, total) in [("", 1840), ("Ratings & Reviews expanded", 210), ("App Privacy details modal open", 64), ("Developer website", 31)] {
            for (day, count) in spread(total, over: window) where count > 0 {
                let action = engagement.isEmpty ? "Page View" : "Tap"
                builder.add(.webPreview, day: day, values: [action, engagement, "Product page", "", "Web Referrer"], counts: [count])
            }
        }
    }

    // MARK: - Other apps

    /// Quiet Timer: 14 people at the cancel screen, 3 stayed.
    static var quiet: ReportsArchive {
        var builder = Builder()
        let window = AnalyticsPeriod(ending: last.adding(-4), length: 28)
        for (event, total) in [("Page views", 14), ("Cancels", 11), ("Saves", 3)] {
            for (day, count) in spread(total, over: window) where count > 0 {
                let saveType = event == "Saves" ? "Don’t cancel" : ""
                builder.add(.retention, day: day, values: [
                    event, "Quiet Pro", "Text message", "Stay a while", "rm-stay", "", "", saveType, "iPhone", "US",
                ], counts: [count])
            }
        }
        builder.add(.retention, day: last, values: [
            "Page views", "Quiet Pro", "Text message", "Stay a while", "rm-stay", "", "", "", "iPhone", "US",
        ], counts: [1])
        return builder.archive(firstChecked: Data.date(month: 11, day: 1))
    }

    /// Parcel Pal: Apple sent every report, with no rows yet.
    static var parcel: ReportsArchive {
        var archive = ReportsArchive()
        archive.apply(ReportsDownload(listed: Dictionary(uniqueKeysWithValues: AppleReportKind.allCases.map { ($0, 2) })), now: Data.date(month: 11, day: 2))
        return archive
    }

    /// Tempo: asked on Nov 10, nothing from Apple yet.
    static var tempo: ReportsArchive {
        var archive = ReportsArchive()
        archive.apply(ReportsDownload(), now: Data.date(month: 11, day: 10))
        return archive
    }

    // MARK: - Helpers

    /// `total` spread over the period's days, evenly, adding up exactly.
    static func spread(_ total: Int, over period: AnalyticsPeriod) -> [(AnalyticsDay, Int)] {
        let days = period.days
        guard !days.isEmpty, total > 0 else { return [] }
        return days.enumerated().map { index, day in
            let start = total * index / days.count
            let end = total * (index + 1) / days.count
            return (day, end - start)
        }
    }

    /// `total` by the plans' parts, adding up exactly: the last has the rest.
    private static func split(_ total: Int, over plans: [SampleReportsStory.Plan]) -> [(name: String, count: Int)] {
        var left = total
        return plans.enumerated().map { index, plan in
            let count = index == plans.count - 1 ? left : Int(Double(total) * plan.share)
            left -= count
            return (plan.name, count)
        }
    }

    /// Facts by kind, then one archive.
    struct Builder {
        var facts: [AppleReportKind: [ReportFact]] = [:]

        mutating func add(_ kind: AppleReportKind, day: AnalyticsDay, values: [String], counts: [Int]) {
            facts[kind, default: []].append(ReportFact(day: day, values: values, counts: counts))
        }

        func archive(firstChecked: Date) -> ReportsArchive {
            var download = ReportsDownload()
            for kind in AppleReportKind.allCases {
                let list = ReportFact.merged(facts[kind] ?? [])
                download.listed[kind] = list.isEmpty ? 0 : 30
                guard !list.isEmpty else { continue }
                // As Apple sends them: everyone without pages, then the
                // Detailed file that names them.
                let standard = kind.namesPages ? ReportFact.merged(list.map { $0.withoutDetails(kind) }) : list
                download.batches.append(ReportBatch(instanceID: "debug-\(kind.rawValue)", kind: kind, processing: last, facts: standard))
                if kind.namesPages {
                    download.batches.append(
                        ReportBatch(instanceID: "debug-\(kind.rawValue)-detailed", kind: kind, isDetailed: true, processing: last, facts: list)
                    )
                }
            }
            var archive = ReportsArchive()
            archive.apply(download, now: firstChecked)
            return archive
        }
    }
}
