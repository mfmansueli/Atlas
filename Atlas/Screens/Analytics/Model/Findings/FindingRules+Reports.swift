//
//  FindingRules+Reports.swift
//  Atlas
//

import Foundation

/// Findings from Apple's newer reports: the cancel screen, billing, pages
/// people delete, crashes and offers. Each says something only when the
/// two sides are clearly apart (at least fairly sure).
extension FindingRules {
    /// Lost to billing a month that makes Billing Grace Period worth saying.
    static let lostToBillingPerMonth = 10

    /// `context` names the languages No Message's territories see, for
    /// Write Messages for N Languages….
    static func reportFindings(_ dataset: AnalyticsDataset, context: AnalyticsContext = .empty, now: Date) -> [AnalyticsFinding] {
        let reports = dataset.reports
        guard !reports.isEmpty else { return [] }
        var findings: [AnalyticsFinding] = []
        // Every report Apple makes for the app starts with the first request.
        let first = ([dataset.firstDay].compactMap(\.self) + reports.facts.values.compactMap { $0.lazy.map(\.day).min() }).min()
        if let last = reports.lastDay(.retention) {
            let through = last.adding(-AppleReportKind.retention.completeAfterDays)
            if let retention = RetentionReport.make(reports, days: reportDays(from: first, through: through)) {
                findings += retentionFindings(retention, context: context, now: now)
            }
        }
        if let last = AppleReportKind.allCases.compactMap({ reports.lastDay($0) }).max() {
            let period = AnalyticsPeriod(ending: last, length: reportDays(from: first, through: last))
            if let lifecycle = LifecycleReport.make(reports, period: period) {
                if let billing = billingFinding(lifecycle, dataset: dataset, now: now) { findings.append(billing) }
                findings += offerFindings(lifecycle, now: now)
            }
            findings += pageFindings(reports, period: period, now: now)
        }
        if let stability = StabilityReport.make(reports, now: AnalyticsDay(now)) {
            if let crash = crashFinding(stability, now: now) {
                findings.append(crash)
            } else if let deletions = deletionFinding(reports, stability: stability, now: now) {
                findings.append(deletions)
            }
        }
        return findings
    }

    /// The days to count up to `last`: 28, or as many as there are since
    /// `first`.
    private static func reportDays(from first: AnalyticsDay?, through last: AnalyticsDay) -> Int {
        guard let first else { return AnalyticsDataset.findingDays }
        return min(AnalyticsDataset.findingDays, max(1, AnalyticsPeriod(first: first, last: last).length))
    }

    // MARK: - Retention

    private static func retentionFindings(_ report: RetentionReport, context: AnalyticsContext, now: Date) -> [AnalyticsFinding] {
        var findings: [AnalyticsFinding] = []
        let offers = report.messages.filter { !$0.isNoMessage && $0.type.lowercased().contains("offer") }
        let texts = report.messages.filter { !$0.isNoMessage && !$0.type.lowercased().contains("offer") }
        let offerCounts = (opened: offers.reduce(0) { $0 + $1.opened }, stayed: offers.reduce(0) { $0 + $1.stayed })
        let textCounts = (opened: texts.reduce(0) { $0 + $1.opened }, stayed: texts.reduce(0) { $0 + $1.stayed })
        if !offers.isEmpty, !texts.isEmpty, case let .higher(confidence) = RetentionReport.groupComparison(offerCounts, against: textCounts) {
            let offerRate = AnalyticsStatistics.rate(count: offerCounts.stayed, total: offerCounts.opened)
            let textRate = AnalyticsStatistics.rate(count: textCounts.stayed, total: textCounts.opened)
            findings.append(AnalyticsFinding(
                id: "retention.offerMessage", source: .builtIn,
                title: String(localized: "Offer messages keep \(offerRate.text); text alone, \(textRate.text)"),
                why: String(localized: """
                Offers give a reason to stay. Add one to text-only messages, starting with the most-canceled \
                subscription.
                """),
                numbers: [
                    FindingNumber(label: String(localized: "With an offer"), value: offerRate.text),
                    FindingNumber(label: String(localized: "Text only"), value: textRate.text),
                ],
                sureness: confidence.howSure,
                surenessDetail: String(localized: "\(AnalyticsText.count(offerCounts.stayed)) of \(AnalyticsText.count(offerCounts.opened)) against \(AnalyticsText.count(textCounts.stayed)) of \(AnalyticsText.count(textCounts.opened)), last \(report.period.length) complete days"),
                action: .retention, secondAction: .offerMessage, date: now, signal: offerRate.fraction,
                size: kept(textCounts, at: offerRate, over: report.period.length)
            ))
        }
        if report.noMessageOpened > 0, case let .higher(confidence) = report.withAgainstWithout {
            let languages = languagesWithoutAMessage(report, context: context)
            findings.append(AnalyticsFinding(
                id: "retention.noMessage", source: .builtIn,
                title: noMessageTitle(report),
                why: String(localized: """
                \(report.noMessage.text) stay without a message, \(report.withMessage.text) with one. \(AnalyticsText.count(report.noMessageOpened)) people hit a cancel \
                screen your messages don’t cover.
                """),
                numbers: [
                    FindingNumber(label: String(localized: "No Message"), value: report.noMessage.text),
                    FindingNumber(label: String(localized: "With a message"), value: report.withMessage.text),
                ],
                sureness: confidence.howSure,
                surenessDetail: String(localized: "\(AnalyticsText.count(report.noMessageStayed)) of \(AnalyticsText.count(report.noMessageOpened)) against \(AnalyticsText.count(report.withMessageStayed)) of \(AnalyticsText.count(report.withMessageOpened))"),
                action: languages > 0 ? .retentionLanguages(count: languages) : .retention, date: now, signal: report.noMessage.fraction,
                size: kept((report.noMessageOpened, report.noMessageStayed), at: report.withMessage, over: report.period.length)
            ))
        }
        return findings
    }

    /// How many more of `group` would have stayed at the other group's rate.
    private static func kept(_ group: (opened: Int, stayed: Int), at rate: AnalyticsRate, over days: Int) -> FindingSize? {
        FindingSize(rate.measured.map { $0.value * Double(group.opened) - Double(group.stayed) }, over: days, unit: .subscribers)
    }

    /// The App Store languages No Message's territories see: where a
    /// message would reach people who get Apple's plain screen now. 0 when
    /// the page's languages aren't known.
    static func languagesWithoutAMessage(_ report: RetentionReport, context: AnalyticsContext) -> Int {
        guard !context.pageLocales.isEmpty, let none = report.messages.first(where: \.isNoMessage) else { return 0 }
        return Set(none.territories.compactMap { context.locale(for: $0)?.code }).count
    }

    // MARK: - Billing

    /// Only when App Store Connect says Billing Grace Period is off, and
    /// after a week: a month worked out from two days says nothing.
    private static func billingFinding(_ report: LifecycleReport, dataset: AnalyticsDataset, now: Date) -> AnalyticsFinding? {
        guard let gracePeriod = dataset.gracePeriod, !gracePeriod.isOn, report.period.length >= AnalyticsDataset.minimumFindingDays,
              report.lost >= AnalyticsStatistics.minimumComparedCount, report.lostPerMonth >= lostToBillingPerMonth
        else { return nil }
        return AnalyticsFinding(
            id: "billing.gracePeriod", source: .builtIn,
            title: String(localized: "\(AnalyticsText.count(report.lost)) lost to failed charges in \(report.period.length) days", comment: "kind:suggestion-title"),
            why: String(localized: """
            Billing Grace Period is off. With it, people keep access 3, 16 or 28 days while Apple retries; more pay.
            """),
            numbers: [
                FindingNumber(label: String(localized: "Couldn’t be charged"), value: AnalyticsText.count(report.couldNotCharge)),
                FindingNumber(label: String(localized: "Recovered"), value: AnalyticsText.count(report.recovered)),
                FindingNumber(label: String(localized: "Lost"), value: AnalyticsText.count(report.lost)),
            ],
            sureness: .sure,
            surenessDetail: String(localized: "Counted by Apple’s subscription event report, every subscriber"),
            action: .billing, date: now, signal: Double(report.lost), size: billingSize(report, subscribers: dataset.subscribers)
        )
    }

    /// What the lost charges would have brought, each at its own
    /// subscription's average proceeds; the subscribers themselves when one
    /// of those has too few charges for an average.
    private static func billingSize(_ report: LifecycleReport, subscribers: [SubscriberFact]) -> FindingSize? {
        let people = FindingSize(Double(report.lost), over: report.period.length, unit: .subscribers)
        var amount = 0.0
        for (name, lost) in report.lostBySubscription {
            let charged = subscribers.filter { $0.subscription == name }
            let charges = charged.reduce(0) { $0 + $1.charges }
            guard charges >= AnalyticsStatistics.minimumTotal else { return people }
            let proceeds = charged.reduce(Decimal(0)) { $0 + $1.proceeds }
            amount += Double(lost) * NSDecimalNumber(decimal: proceeds).doubleValue / Double(charges)
        }
        return FindingSize(amount, over: report.period.length, unit: .dollars) ?? people
    }

    // MARK: - Offers

    private static func offerFindings(_ report: LifecycleReport, now: Date) -> [AnalyticsFinding] {
        guard let average = report.offerAverage else { return [] }
        return report.offers.compactMap { offer -> AnalyticsFinding? in
            guard offer.standing == .worse, let measured = offer.rate.measured else { return nil }
            return AnalyticsFinding(
                id: "offer.\(offer.name)", source: .builtIn,
                title: String(localized: "\(offer.name): \(AnalyticsText.count(offer.paidAfterwards)) of \(AnalyticsText.count(offer.started)) stayed at full price"),
                why: String(localized: "That’s \(AnalyticsText.percent(measured.value)) against \(AnalyticsText.percent(average)) for all your offers. Check its audience, length and price."),
                numbers: [
                    FindingNumber(label: String(localized: "Paid afterwards"), value: AnalyticsText.percent(measured.value)),
                    FindingNumber(label: String(localized: "Every offer"), value: AnalyticsText.percent(average)),
                ],
                sureness: measured.howSure,
                surenessDetail: offer.rate.detail(),
                action: .pricing(territory: nil), date: now, signal: measured.value,
                // Against the other offers, as its test is.
                size: FindingSize(
                    ((measured.reference ?? average) - measured.value) * Double(measured.total), over: report.period.length, unit: .paidPlans
                )
            )
        }
    }

    // MARK: - Product pages

    /// A custom page whose downloads are deleted within 30 days clearly
    /// more often than the default page's.
    private static func pageFindings(_ reports: ReportsArchive, period: AnalyticsPeriod, now: Date) -> [AnalyticsFinding] {
        let defaultName = ProductPageNumbers.defaultPageName
        let reports = reports.byPage
        // An In-App Event's page isn't a product page to fix.
        let installs = reports.records(.installs).within(period).filter { !$0.lower(.pageType).contains("event") }
        let byPage = Dictionary(grouping: installs) { ReportsArchive.pageName($0, defaultName: defaultName) ?? "" }
        guard byPage[defaultName] != nil else { return [] }
        let reference = AfterDownloadNumbers.make(reports, period: period) { ReportsArchive.pageName($0, defaultName: defaultName) == defaultName }
        return byPage.keys.filter { !$0.isEmpty && $0 != defaultName }.sorted().compactMap { page -> AnalyticsFinding? in
            let numbers = AfterDownloadNumbers.make(reports, period: period) { ReportsArchive.pageName($0, defaultName: defaultName) == page }
            let outcome = AnalyticsStatistics.compare(
                count: min(numbers.recentDeletions, numbers.installs), total: numbers.installs,
                previousCount: min(reference.recentDeletions, reference.installs), previousTotal: reference.installs,
                minimumTotal: AnalyticsStatistics.minimumTotal, minimumCount: AnalyticsStatistics.minimumCount
            ).outcome
            guard case let .higher(confidence) = outcome else { return nil }
            let rate = numbers.deletedWithin30
            let base = reference.deletedWithin30
            return AnalyticsFinding(
                id: "page.deletes.\(page)", source: .builtIn,
                title: pageDeletesTitle(page: page, rate: rate, base: base),
                why: String(localized: """
                \(rate.text) delete it within 30 days, \(base.text) from the default page. The page may promise what the app \
                doesn’t show.
                """),
                numbers: [
                    FindingNumber(label: String(localized: "Deleted in 30 days"), value: rate.text),
                    FindingNumber(label: String(localized: "Default page"), value: base.text),
                ],
                sureness: confidence.howSure,
                surenessDetail: String(localized: "\(AnalyticsText.count(numbers.recentDeletions)) of \(AnalyticsText.count(numbers.installs)) installs, a sample of people who share analytics"),
                action: .productPage(name: page), secondAction: .pageScreenshots(name: page), date: now, signal: rate.fraction
            )
        }
    }

    // MARK: - Versions

    private static func crashFinding(_ report: StabilityReport, now: Date) -> AnalyticsFinding? {
        guard report.headline != nil, let times = report.times, case let .higher(confidence) = report.comparison, let previous = report.previous
        else { return nil }
        let new = report.latest.perThousand.map(AnalyticsText.perThousand) ?? "—"
        let old = previous.perThousand.map(AnalyticsText.perThousand) ?? "—"
        return AnalyticsFinding(
            id: "\(stabilityPrefix)crashes.\(report.latest.version)", source: .builtIn,
            // At most 8 words: the banner's headline says "on the same days".
            title: String(
                localized: "\(report.latest.version) crashes \(AnalyticsText.times(times)) as often as \(previous.version)", comment: "kind:suggestion-title"
            ),
            why: report.mostAffected.map { String(localized: "Most of it is on \($0.device). In a phased release, pausing stops it reaching more people.") }
                ?? String(localized: "In a phased release, pause it while you fix it."),
            numbers: [
                FindingNumber(
                    label: String(localized: "Crashes per \(AnalyticsText.thousand) sessions · \(report.latest.version)", comment: "kind:label"), value: new
                ),
                FindingNumber(label: previous.version, value: old),
            ],
            sureness: confidence.howSure,
            surenessDetail: String(localized: "\(AnalyticsText.count(report.latest.crashes)) crashes in \(AnalyticsText.count(report.latest.sessions)) sessions against \(AnalyticsText.count(previous.crashes)) in \(AnalyticsText.count(previous.sessions)), a sample"),
            action: .stability, date: now, signal: report.times
        )
    }

    /// Deletions rose with the newest version while crashes didn't: what
    /// changed is likely in the app itself.
    private static func deletionFinding(_ reports: ReportsArchive, stability: StabilityReport, now: Date) -> AnalyticsFinding? {
        guard let previous = stability.previous, stability.comparison == .same || stability.comparison.isLower else { return nil }
        let new = AfterDownloadNumbers.make(reports, period: stability.period) { $0[.appVersion] == stability.latest.version }
        let old = AfterDownloadNumbers.make(reports, period: stability.period) { $0[.appVersion] == previous.version }
        guard new.deviceDays >= AnalyticsStatistics.minimumTotal, old.deviceDays >= AnalyticsStatistics.minimumTotal,
              new.olderDeletions + old.olderDeletions >= AnalyticsStatistics.minimumComparedCount
        else { return nil }
        // Only people who had the app before: every new download gets the
        // newest version, and new people delete most.
        let newRate = Double(new.olderDeletions) * 1000 / Double(new.deviceDays)
        let oldRate = Double(old.olderDeletions) * 1000 / Double(old.deviceDays)
        // Deletions per device-day: the same devices repeat every day, so
        // the days aren't independent and a plain test would be too sure.
        // The test is widened by `AfterDownloadNumbers.deviceDayDispersion`.
        let comparison = AnalyticsStatistics.compareCounts(
            new.olderDeletions, exposure: Double(new.deviceDays), previous: old.olderDeletions, previousExposure: Double(old.deviceDays),
            dispersion: AfterDownloadNumbers.deviceDayDispersion
        )
        guard case let .higher(confidence) = comparison.outcome else { return nil }
        return AnalyticsFinding(
            id: "\(stabilityPrefix)deletions.\(stability.latest.version)", source: .builtIn,
            title: String(localized: "Deletions rose with \(stability.latest.version); crashes didn’t"),
            why: String(
                localized: """
                \(AnalyticsText.perThousand(newRate)) per \(AnalyticsText.thousand) device-days on \(stability.latest.version), \(AnalyticsText.perThousand(oldRate)) on \
                \(previous.version). Something new may put people off; check its reviews.
                """,
                comment: "kind:description · deletions per 1,000 device-days, newest version against the one before"
            ),
            numbers: [
                FindingNumber(
                    label: String(
                        localized: "Deletions per \(AnalyticsText.thousand) device-days · \(stability.latest.version)",
                        comment: "kind:label · a device-day is one device active on one day"
                    ),
                    value: AnalyticsText.perThousand(newRate)
                ),
                FindingNumber(label: previous.version, value: AnalyticsText.perThousand(oldRate)),
            ],
            sureness: confidence.howSure,
            surenessDetail: String(
                localized: """
                \(AnalyticsText.count(new.olderDeletions)) deletions by people who had the app 30 days, in \(AnalyticsText.count(new.deviceDays)) device-days against \
                \(AnalyticsText.count(old.olderDeletions)) in \(AnalyticsText.count(old.deviceDays)), the same days. A sample; the same devices \
                count every day, so the test is wider.
                """,
                comment: "kind:tooltip · how sure deletions rose"
            ),
            action: .changes, date: now, signal: newRate
        )
    }

    // MARK: - Titles

    /// “No message keeps half as many people” (README-An2, November 25):
    /// the result first; the rates are in the sentence under it.
    private static func noMessageTitle(_ report: RetentionReport) -> String {
        switch times(report.withMessage.fraction, over: report.noMessage.fraction) {
        case 2: String(localized: "No message keeps half as many people", comment: "kind:suggestion-title")
        case 3: String(localized: "No message keeps a third as many people", comment: "kind:suggestion-title")
        case 4: String(localized: "No message keeps a quarter as many people", comment: "kind:suggestion-title")
        default: String(localized: "No message keeps fewer people", comment: "kind:suggestion-title")
        }
    }

    /// “People from “Mood tracking” delete twice as often”: no app name,
    /// which can be several words, so the title stays within 8.
    private static func pageDeletesTitle(page: String, rate: AnalyticsRate, base: AnalyticsRate) -> String {
        switch times(rate.fraction, over: base.fraction) {
        case 2: String(localized: "People from “\(page)” delete twice as often", comment: "kind:suggestion-title")
        case 3: String(localized: "People from “\(page)” delete 3× as often", comment: "kind:suggestion-title")
        case 4: String(localized: "People from “\(page)” delete 4× as often", comment: "kind:suggestion-title")
        default: String(localized: "People from “\(page)” delete more often", comment: "kind:suggestion-title")
        }
    }

    /// 2, 3 or 4 when `value` is about that many times `reference`, for a
    /// title in words; nil otherwise.
    static func times(_ value: Double?, over reference: Double?) -> Int? {
        guard let value, let reference, reference > 0 else { return nil }
        let ratio = value / reference
        let whole = Int(ratio.rounded())
        return (2...4).contains(whole) && abs(ratio - Double(whole)) < 0.35 ? whole : nil
    }
}
