//
//  DebugOfferResults.swift
//  Atlas
//

#if DEBUG
import Foundation

/// Board 101's samples for Pricing → Results on Lumen Journal, today Nov
/// 29, 2026, Apple's reports through Nov 27 (Nov 25–27 still arriving):
///
/// - `small`: Alba's numbers. Lumen Plus Annual's free week went live on
///   Nov 6; 0 of 24 downloads started it by Nov 24, none paid; about 8
///   downloads a week. A US price waits in Review & Push.
/// - `big`: the larger app. The free week became a 3-day trial on Oct 12:
///   fewer trials (13.2% → 9.8%), more of them paid (40.8% → 49.3%), paid
///   per download worse (6.7% → 5.5%); Annual's US price went down on Nov 2.
/// - `noOffer`: downloads, but no trial and no offer pushed.
@MainActor
enum DebugOfferResults {
    enum Sample {
        case small
        case big
        case noOffer
    }

    static let today = PricingSampleData.date("2026-11-29")
    static let through = AnalyticsDay(PricingSampleData.date("2026-11-27"))

    private static let annualID = SamplePricingCatalog.lumenAnnualID
    private static let appID = DebugFixtures.AppID.lumen

    static func input(_ sample: Sample, salesState: SalesState = .ready) -> PricingSalesInput {
        var input = PricingSalesInput(salesState: salesState)
        input.salesDays = Set((through.number - 120)...through.number)
        switch sample {
        case .small:
            // Oct 8–Nov 4: 30 downloads; Nov 6–24: 24; Nov 25–27: 3.
            add(downloads: 30, from: day("2026-10-08"), days: 28, to: &input)
            add(downloads: 24, from: day("2026-11-06"), days: 19, to: &input)
            add(downloads: 3, from: day("2026-11-25"), days: 3, to: &input)
        case .big:
            addBig(to: &input)
        case .noOffer:
            add(downloads: 240, from: through.adding(-59), days: 60, to: &input)
        }
        return input
    }

    /// The pushes each sample read: the free week, or its replacement and
    /// Annual's US price.
    static func records(_ sample: Sample) -> [PushRecord] {
        guard let annual else { return [] }
        let builder = IntroductoryOfferChangeBuilder(app: DebugFixtures.lumen)
        switch sample {
        case .small:
            let week = builder.change(for: NewIntroductoryOffer(mode: .freeTrial, duration: .oneWeek), subscription: annual)
            return [record(week, on: "2026-11-05")]
        case .big:
            let trial = builder.change(
                for: NewIntroductoryOffer(mode: .freeTrial, duration: .threeDays), subscription: annual,
                replacing: NewIntroductoryOffer(mode: .freeTrial, duration: .oneWeek).summary
            )
            return [record(usPrice(old: "$39.99", new: "$34.99"), on: "2026-11-02"), record(trial, on: "2026-10-11")]
        case .noOffer:
            return []
        }
    }

    /// Annual's US price, waiting in Review & Push (`small`).
    static var queuedUSPrice: PendingChange {
        usPrice(old: "$39.99", new: "$29.99")
    }

    // MARK: - Private

    private static var annual: PricingProduct? {
        SamplePricingCatalog.catalog(for: appID).product(id: annualID)
    }

    private static func usPrice(old: String, new: String) -> PendingChange {
        PendingChange(
            id: PriceChangeFactory.changeID(productID: annualID, territoryID: "USA"), appID: appID, section: .subscriptionPricing,
            group: String(localized: "Subscription Pricing · \(annual?.name ?? "")"), title: "United States", flagRegion: "US",
            oldValue: old, newValue: new, requests: []
        )
    }

    private static func record(_ change: PendingChange, on day: String) -> PushRecord {
        PushRecord(
            date: PricingSampleData.date(day).addingTimeInterval(17 * 3600), appID: appID, appName: DebugFixtures.lumen.name,
            title: change.group, pushed: [change]
        )
    }

    /// Before Oct 11 (Sep 13–Oct 10): 3,120 downloads, 412 trials, 168 of
    /// 412 paid, 40 bought without one. From Oct 12: 3,100 downloads in 28
    /// days, 304 trials, 150 of 304 paid, 20 without one; the same pace
    /// through Nov 27.
    private static func addBig(to input: inout PricingSalesInput) {
        let before = day("2026-09-13")
        add(downloads: 3120, from: before, days: 28, to: &input)
        add(.trialStart, 412, from: before, days: 28, to: &input)
        add(.paidFromTrial, 168, from: before, days: 28, to: &input)
        add(.cancellation, 244, from: before, days: 28, to: &input)
        add(.paidStart, 40, from: before, days: 28, to: &input)
        let after = day("2026-10-12")
        let days = through.number - after.number + 1
        let scale = Double(days) / 28
        add(downloads: Int(3100 * scale), from: after, days: days, to: &input)
        add(.trialStart, Int(304 * scale), from: after, days: days, to: &input)
        add(.paidFromTrial, Int(150 * scale), from: after, days: days, to: &input)
        add(.cancellation, Int(154 * scale), from: after, days: days, to: &input)
        add(.paidStart, Int(20 * scale), from: after, days: days, to: &input)
    }

    private static func add(downloads total: Int, from first: AnalyticsDay, days: Int, to input: inout PricingSalesInput) {
        for (index, count) in spread(total, over: days).enumerated() where count > 0 {
            var fact = EngagementFact(day: first.adding(index), territory: "US", source: "App Store Search", device: "iPhone")
            fact.downloads = count
            input.engagement.append(fact)
        }
    }

    private static func add(_ kind: SubscriptionEventKind, _ total: Int, from first: AnalyticsDay, days: Int, to input: inout PricingSalesInput) {
        for (index, count) in spread(total, over: days).enumerated() where count > 0 {
            input.events.append(SubscriptionEventFact(
                day: first.adding(index), appID: appID, kind: kind, subscription: annual?.name ?? "", territory: "US",
                quantity: count, subscriptionID: annualID
            ))
        }
    }

    /// `total` over `days`, as evenly as whole numbers go.
    private static func spread(_ total: Int, over days: Int) -> [Int] {
        guard days > 0 else { return [] }
        return (0..<days).map { index in total * (index + 1) / days - total * index / days }
    }

    private static func day(_ text: String) -> AnalyticsDay {
        AnalyticsDay(PricingSampleData.date(text))
    }
}
#endif
