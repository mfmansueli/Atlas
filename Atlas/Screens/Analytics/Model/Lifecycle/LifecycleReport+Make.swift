//
//  LifecycleReport+Make.swift
//  Atlas
//

import Foundation

extension LifecycleReport {
    /// nil when Apple hasn't sent a subscription event row.
    static func make(_ reports: ReportsArchive, period: AnalyticsPeriod) -> LifecycleReport? {
        let all = reports.records(.subscriptionEvents)
        guard !all.isEmpty else { return nil }
        let events = all.within(period)
        let through = all.last?.day ?? period.last
        let (offers, average) = offers(events, all: all, through: through)
        let voluntary = events.filter { $0.lower(.grouping).hasPrefix("voluntary churn") }
        let involuntary = events.filter { $0.lower(.grouping).hasPrefix("involuntary churn") }
        let states = reports.records(.subscriptionStates)
        let stateDay = states.last?.day
        let latest = states.filter { $0.day == stateDay }
        return LifecycleReport(
            period: period,
            offers: offers,
            offerAverage: average,
            couldNotCharge: events.filter(isFirstFailedCharge).total(),
            recovered: events.filter { $0.lower(.grouping).hasPrefix("recoveries from billing") }.total(),
            lost: involuntary.total(),
            lostBySubscription: Dictionary(grouping: involuntary) { $0[.subscription] }.mapValues { $0.total() },
            cancellations: voluntary.total() + involuntary.total(),
            inGracePeriod: stateDay == nil ? nil : latest.filter { $0.lower(.subType) == "grace period" }.total(),
            inBillingRetry: stateDay == nil ? nil : latest.filter { $0.lower(.subType) == "billing retry" }.total(),
            renewalOff: renewalOff(latest),
            planChanges: planChanges(events),
            cancelReasons: cancelReasons(voluntary + involuntary)
        )
    }

    /// Active subscriptions (trials, offers and paid plans; not billing
    /// issues or churned ones) whose Auto-Renew Status is off. A file saved
    /// before Atlas kept the column says nothing.
    private static func renewalOff(_ states: [ReportRecord]) -> RenewalOff? {
        let active = states.filter { ["subscription offers", "paid plans"].contains($0.lower(.grouping)) && !$0[.autoRenew].isEmpty }
        guard let day = active.first?.day, active.total() > 0 else { return nil }
        return RenewalOff(count: active.filter { $0.lower(.autoRenew) == "auto-renew off" }.total(), active: active.total(), day: day)
    }

    /// A charge that failed, counted once: with Billing Grace Period on, the
    /// same subscription enters the grace period and then billing retry
    /// ("Entered Billing Retry from Grace Period").
    private static func isFirstFailedCharge(_ event: ReportRecord) -> Bool {
        event.lower(.grouping).hasPrefix("entered billing") && !event.lower(.subType).hasSuffix("from grace period")
    }

    /// Trials, paid starts and trial → paid for the events `matching`
    /// lets through, e.g. one product page's. A trial counts as paid only in
    /// Apple's group "Paid Subscriptions from Offers": "Entered Billing
    /// Retry from Free Trial" is a trial Apple couldn't charge.
    static func subscribers(_ events: [ReportRecord]) -> SubscriberCounts {
        var counts = SubscriberCounts()
        for event in events {
            let grouping = event.lower(.grouping)
            let subType = event.lower(.subType)
            let count = event.count()
            if grouping.hasPrefix("offer starts"), subType.contains("free trial") || event.lower(.offerType).contains("intro") {
                counts.trials += count
            }
            let isPaidFromOffer = grouping.hasPrefix("paid subscriptions from offers")
            if grouping.hasPrefix("paid subscription starts") || isPaidFromOffer { counts.paid += count }
            if isPaidFromOffer, subType.hasSuffix("from free trial") { counts.trialConverted += count }
            if subType.hasSuffix("from free trials"), grouping.contains("churn") { counts.trialLapsed += count }
        }
        return counts
    }

    private static func offers(_ events: [ReportRecord], all: [ReportRecord], through: AnalyticsDay) -> ([Offer], Double?) {
        let starts = events.filter { $0.lower(.grouping).hasPrefix("offer starts") }
        let paid = events.filter { $0.lower(.grouping).hasPrefix("paid subscriptions from offers") }
        let name: (ReportRecord) -> String = { record in
            record[.offerName].isEmpty ? record[.offerType].isEmpty ? record[.subType] : record[.offerType] : record[.offerName]
        }
        let startsByName = Dictionary(grouping: starts, by: name)
        let paidByName = Dictionary(grouping: paid, by: name)
        // Offers that ended without paying. Apple's rate divides by offers
        // that ended: people still inside one haven't decided yet.
        let lapsed = events.filter { event in
            let subType = event.lower(.subType)
            let isPaidPlan = subType.hasSuffix("from paid") || subType.contains("from paid subscription") || subType.contains("from paid plan")
            return event.lower(.grouping).contains("churn") && subType.contains(" from ") && !isPaidPlan
        }
        let namesLapsed = lapsed.contains { !$0[.offerName].isEmpty || !$0[.offerType].isEmpty }
        let lapsedByName = namesLapsed ? Dictionary(grouping: lapsed, by: name) : [:]
        let total = { (offer: String) -> Int in
            let paid = paidByName[offer]?.total() ?? 0
            // Without named endings, people who started are the best base left.
            return namesLapsed ? paid + (lapsedByName[offer]?.total() ?? 0) : startsByName[offer]?.total() ?? 0
        }
        let base = startsByName.keys.reduce(0) { $0 + total($1) }
        let converted = startsByName.keys.reduce(0) { $0 + (paidByName[$1]?.total() ?? 0) }
        let average = base > 0 ? Double(converted) / Double(base) : nil
        let names = startsByName.keys.sorted()
        // When the first people reach the regular price, for an offer too
        // young to have a rate.
        var young: [String: AnalyticsDay] = [:]
        for offerName in names where (paidByName[offerName]?.total() ?? 0) == 0 {
            let firstStart = all.filter { name($0) == offerName && $0.lower(.grouping).hasPrefix("offer starts") }.map(\.day).min()
            let length = startsByName[offerName]?.compactMap { OfferDuration.days($0[.offerDuration]) }.max()
            if let firstRenewal = firstStart.flatMap({ start in length.map { start.adding($0) } }), firstRenewal > through {
                young[offerName] = firstRenewal
            }
        }
        // Each offer against the others together (itself left out), all
        // offers tested at once; a too-young one has no rate yet.
        let rates = AnalyticsStatistics.rowRates(
            names.map { young[$0] == nil ? (count: paidByName[$0]?.total() ?? 0, total: total($0)) : (count: nil, total: nil) },
            all: (count: converted, total: base)
        )
        let offers = zip(names, rates).map { offerName, rate -> Offer in
            let records = startsByName[offerName] ?? []
            return Offer(
                name: offerName,
                type: records.first { !$0[.offerType].isEmpty }?[.offerType] ?? "",
                subscriptions: Set(records.map { $0[.subscription] }).filter { !$0.isEmpty }.sorted(),
                started: records.total(),
                paidAfterwards: paidByName[offerName]?.total() ?? 0,
                rate: rate,
                standing: rate.measured?.standing,
                firstRenewal: young[offerName]
            )
        }
        .sorted { ($0.started, $1.name) > ($1.started, $0.name) }
        return (offers, average)
    }

    private static func planChanges(_ events: [ReportRecord]) -> [Count] {
        let changes = events.filter { $0.lower(.subType) == "plan changes" || !$0[.planChange].isEmpty }
        let total = changes.total()
        return [
            (String(localized: "Upgraded"), "upgrade"), (String(localized: "Downgraded"), "downgrade"), (String(localized: "Crossgraded"), "crossgrade"),
        ].map { title, word in
            let count = changes.filter { $0.lower(.planChange).contains(word) }.total()
            return Count(name: title, detail: "", count: count, share: total > 0 ? Double(count) / Double(total) : 0)
        }
    }

    private static func cancelReasons(_ churn: [ReportRecord]) -> [Count] {
        let total = churn.total()
        let reasons: [(String, String, (String) -> Bool)] = [
            (String(localized: "Canceled"), String(localized: "The subscriber turned off renewal"), { $0.contains("auto-renew") }),
            (String(localized: "Billing issue"), String(localized: "Apple couldn’t charge them"), { $0.contains("billing") }),
            (String(localized: "Price increase"), String(localized: "Didn’t agree to a new price"), { $0.contains("price") }),
            (String(localized: "Removed from sale"), "", { $0.contains("removed") }),
        ]
        var counted = 0
        var rows = reasons.map { name, detail, matches in
            let count = churn.filter { matches($0.lower(.cancelReason)) }.total()
            counted += count
            return Count(name: name, detail: detail, count: count, share: total > 0 ? Double(count) / Double(total) : 0)
        }
        let other = total - counted
        rows.append(Count(name: String(localized: "Other"), detail: "", count: other, share: total > 0 ? Double(other) / Double(total) : 0))
        return rows
    }
}
