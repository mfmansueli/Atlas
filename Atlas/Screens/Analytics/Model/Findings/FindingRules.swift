//
//  FindingRules.swift
//  Atlas
//

import Foundation

/// Atlas's own findings, worked out from the numbers after each
/// download. Each one names a likely cause it can see, and never more
/// than the data supports.
enum FindingRules {
    /// A price this many times the purchasing-power price is worth saying.
    static let priceRatio = 1.3
    /// This share of cancellations before the first renewal is worth saying.
    static let earlyCancellationShare = 0.4
    /// Territories with a finding each, at most.
    static let territoryLimit = 3

    static func findings(_ dataset: AnalyticsDataset, context: AnalyticsContext, now: Date = .now) -> [AnalyticsFinding] {
        // Against the days before: these wait until there are enough of them.
        let fallen = steps(dataset, context: context, now: now)
        var findings = fallen + impressionFindings(dataset, context: context, now: now)
        // Nothing to compare: these take the complete days there are.
        findings += zeros(dataset, besides: Set(fallen.map(\.id)), now: now)
        if let period = dataset.findingPeriod {
            findings += territories(dataset, period: period, context: context, now: now)
            findings += missingLanguage(dataset, period: period, context: context, now: now)
        }
        if let period = dataset.salesFindingPeriod {
            findings += trialPrices(dataset, period: period, context: context, now: now)
            if let early = earlyCancellations(dataset, period: period, context: context, now: now) { findings.append(early) }
        }
        findings += keywordRoom(context, now: now)
        findings += reportFindings(dataset, context: context, now: now)
        return ordered(findings, at: dataset.findingPeriod.map { dataset.totals(in: $0) } ?? FunnelTotals())
    }

    /// The step that lost the most people against the previous 28 days, with
    /// the source and country most of it is in, when there is one.
    private static func steps(_ dataset: AnalyticsDataset, context: AnalyticsContext, now: Date) -> [AnalyticsFinding] {
        guard let report = FunnelReport.make(dataset, days: 28), let worst = report.worstStep, let comparison = worst.comparison,
              let before = report.previousTotals?.rate(worst.stage),
              // Source by source it fell, but the plain rate didn't: "fell from
              // 8% to 9%" would read as a mistake.
              let old = before.fraction, let new = worst.rate.fraction, new < old
        else { return [] }
        let name = worst.stage.rateTitle
        let origin = origin(of: worst.stage, in: report, dataset: dataset)
        var numbers = [
            FindingNumber(label: String(localized: "Last 28 days"), value: worst.rate.text),
            FindingNumber(label: String(localized: "28 days before"), value: before.text),
            FindingNumber(label: String(localized: "Difference"), value: comparison.pointsText),
        ]
        if let origin {
            numbers.append(FindingNumber(
                label: String(
                    localized: "\(impressionSourceName(origin.place.source)) in \(origin.place.countryName)",
                    comment: "kind:label · a finding's number: a source in a country"
                ),
                value: AnalyticsText.percent(origin.now),
                note: String(localized: "\(AnalyticsText.percent(origin.before)) before", comment: "kind:label · the same number in the days before")
            ))
        }
        return [AnalyticsFinding(
            id: "step.\(worst.stage.rawValue)", source: .builtIn,
            title: String(localized: "\(name) fell from \(before.text) to \(worst.rate.text)."),
            why: origin.map(originWhy) ?? stepWhy(worst.stage),
            numbers: numbers,
            sureness: comparison.outcome.howSure ?? .notVerySure,
            surenessDetail: worst.rate.detail(),
            action: action(for: worst.stage, locale: origin.flatMap { context.locale(for: $0.place.territory)?.code }),
            date: now, signal: worst.rate.fraction, size: stepSize(worst, in: report)
        )]
    }

    /// Where a step is fixed, on `locale`'s page when one is to blame.
    static func action(for stage: FunnelStage, locale: String? = nil) -> FindingAction {
        switch stage.fixSection {
        case .screenshots: .screenshots(locale: locale)
        case .storePage: .storePage(locale: locale)
        case .inAppTexts: .inAppTexts
        case .pricing: .pricing(territory: nil)
        case .retention: .retention
        case .productPages: .productPage(name: nil)
        case .stability: .stability
        case .billing: .billing
        case .app: .appCode
        }
    }

    /// Only for the store page's steps: the sales files don't name a source.
    private static func origin(of stage: FunnelStage, in report: FunnelReport, dataset: AnalyticsDataset) -> FallOrigin? {
        guard let rate = StoreRate(stage), let previous = report.previous else { return nil }
        return .ofRate(RatePart.parts(rate, of: dataset.engagement, period: report.period, previous: previous, by: SourceInCountry.init))
    }

    private static func originWhy(_ origin: FallOrigin) -> String {
        let place = (source: impressionSourceName(origin.place.source), country: origin.place.countryName)
        let rates = "\(AnalyticsText.percent(origin.before)) → \(AnalyticsText.percent(origin.now))"
        return String(
            localized: "Most of it is \(place.source) in \(place.country): \(rates). Start with that country’s page.",
            comment: "kind:why · a funnel step that fell, and the one source and country most of the fall is in"
        )
    }

    /// What the step lost at its earlier rate, in its own people; page views
    /// as the downloads they would have brought.
    private static func stepSize(_ step: FunnelStep, in report: FunnelReport) -> FindingSize? {
        let days = report.period.length
        guard let lost = report.lost(step) else { return nil }
        return switch step.stage {
        case .impressions: nil
        case .pageViews: FindingSize(report.carried(.downloads).map { lost * min($0, 1) }, over: days, unit: .downloads)
        case .downloads: FindingSize(lost, over: days, unit: .downloads)
        case .trials: FindingSize(lost, over: days, unit: .trials)
        case .paid: FindingSize(lost, over: days, unit: .paidPlans)
        }
    }

    private static func stepWhy(_ stage: FunnelStage) -> String {
        switch stage {
        case .impressions, .pageViews:
            String(localized: "Search and browse show the icon, name, subtitle and first three screenshots.")
        case .downloads:
            String(localized: "On the page: first lines, screenshots, ratings.")
        case .trials:
            String(
                localized: "Trials start on the paywall. Next: check onboarding still reaches it and it names the free trial.",
                comment: "kind:why · a funnel finding on trials: what decides the step and what to check"
            )
        case .paid:
            String(localized: "At the end of a trial the price decides. Check it against each country’s purchasing power.")
        }
    }

    /// Territories whose trials convert surely less than the rest of the
    /// app's (tested together, the territory left out of the rest) while
    /// the price is well above purchasing power.
    private static func trialPrices(_ dataset: AnalyticsDataset, period: AnalyticsPeriod, context: AnalyticsContext, now: Date) -> [AnalyticsFinding] {
        guard let report = SubscriptionsReport.make(dataset, period: period), let average = report.trialAverage else { return [] }
        let name = dataset.appName
        return report.territories.compactMap { row -> AnalyticsFinding? in
            guard let price = context.prices[row.code], price.ratio >= priceRatio,
                  let rate = row.trialToPaid.measured, rate.standing == .worse
            else { return nil }
            let rest = rate.reference ?? average
            let ratio = price.ratio.formatted(.number.precision(.fractionLength(1)))
            return AnalyticsFinding(
                id: "territory.paid.\(row.code)", source: .builtIn,
                title: String(localized: "\(row.name) converts fewer trials than \(name)’s average"),
                why: String(localized: "The \(price.productName) price there is \(ratio)× the purchasing-power price."),
                numbers: [
                    FindingNumber(
                        label: String(localized: "Trial → paid"), value: String(localized: "\(row.paid) of \(row.ended)"),
                        note: String(localized: "\(name) \(AnalyticsText.wholePercent(rest))")
                    ),
                    FindingNumber(
                        label: String(localized: "\(price.productName) price"), value: price.priceText,
                        note: String(localized: "purchasing power \(price.suggestedText)")
                    ),
                ],
                sureness: rate.howSure,
                surenessDetail: String(
                    localized: "\(row.paid) of \(row.ended) trials became paid. The 90% range \(AnalyticsText.wholePercent(rate.low))–\(AnalyticsText.wholePercent(rate.high)) stays below the rest of \(name)’s \(AnalyticsText.wholePercent(rest)).",
                    comment: "kind:tooltip · a territory's trial → paid against the rest of the app"
                ),
                action: .pricing(territory: row.code), date: now, signal: rate.value,
                size: FindingSize((rest - rate.value) * Double(row.ended), over: period.length, unit: .paidPlans)
            )
        }
    }

    /// Many cancellations before the first renewal, and nothing shown to
    /// people when they tap Cancel Subscription.
    private static func earlyCancellations(
        _ dataset: AnalyticsDataset, period: AnalyticsPeriod, context: AnalyticsContext, now: Date
    ) -> AnalyticsFinding? {
        guard context.liveRetentionMessages == 0, let report = SubscriptionsReport.make(dataset, period: period),
              let share = report.earlyShare.measured, share.low >= earlyCancellationShare
        else { return nil }
        // The claim is "at least 40%": how sure is its test, not the range's width.
        let score = AnalyticsStatistics.zScore(count: share.count, total: share.total, against: earlyCancellationShare)
        return AnalyticsFinding(
            id: "retention.early", source: .builtIn,
            // A share of the cancellations, never of the subscribers.
            title: String(
                localized: "\(AnalyticsText.wholePercent(share.value)) of cancellations come before the first renewal", comment: "kind:suggestion-title"
            ),
            why: String(
                localized: "\(AnalyticsText.count(report.earlyCancellations)) came that early, with no retention message in use. One can show an offer at Cancel Subscription.",
                comment: "kind:suggestion-why"
            ),
            numbers: [
                FindingNumber(
                    label: String(localized: "Cancellations, \(period.length) days", comment: "kind:label · a finding's number"),
                    value: AnalyticsText.count(report.cancellations)
                ),
                FindingNumber(
                    label: String(localized: "Before the first renewal"), value: AnalyticsText.count(report.earlyCancellations),
                    note: AnalyticsText.wholePercent(share.value)
                ),
                FindingNumber(label: String(localized: "Retention messages in use", comment: "kind:label · an Analytics finding's number"), value: "0"),
            ],
            sureness: AnalyticsStatistics.howSure(score: score),
            surenessDetail: String(
                localized: "\(report.earlyCancellations) of \(report.cancellations) cancellations, 90% range \(AnalyticsText.wholePercent(share.low))–\(AnalyticsText.wholePercent(share.high))."
            ),
            action: .retention, date: now, signal: share.value
        )
    }
}
