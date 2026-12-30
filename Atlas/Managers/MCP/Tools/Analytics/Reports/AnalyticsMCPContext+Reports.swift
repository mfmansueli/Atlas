//
//  AnalyticsMCPContext+Reports.swift
//  Atlas
//

import Foundation

/// What the newer reports' tools share: where a report stands, and the
/// period they answer for.
extension AnalyticsMCPContext {
    var reports: ReportsArchive { dataset.reports }

    /// Where `kind` stands, as Reports from Apple shows it.
    func status(_ kind: AppleReportKind) -> ReportStatus {
        reports.status(kind, asked: store.record(for: app.id).askedOn, sellsSubscriptions: dataset.sellsSubscriptions, now: store.now())
    }

    /// "ready" through a day, "noRows" (Apple sent it empty), "asked" (not
    /// due yet), "notAsked", "weeklyOrMonthlyOnly", "notListed", or
    /// "noData" with Apple's reason.
    func reportStatus(_ kind: AppleReportKind) -> JSONValue {
        var object: [String: JSONValue] = ["report": .string(kind.title), "sample": .bool(kind.isSample)]
        let current = status(kind)
        switch current {
        case let .ready(through):
            object["status"] = "ready"
            object["through"] = .string(through.iso)
        case .sentEmpty:
            object["status"] = "noRows"
        case let .waiting(_, expectedBy):
            object["status"] = "asked"
            object["expectedBy"] = .string(AnalyticsDay(expectedBy).iso)
        case .notAsked:
            object["status"] = "notAsked"
        case .weeklyOrMonthlyOnly:
            object["status"] = "weeklyOrMonthlyOnly"
        case .notListed:
            object["status"] = "notListed"
        case let .noData(reason):
            object["status"] = "noData"
            object["reason"] = .string(reason.rawValue)
        }
        if let detail = current.detail { object["why"] = .string(detail) }
        let partial = reports.detailedOnlyDays(kind)
        if let first = partial.first, let last = partial.last {
            object["partialDays"] = [
                "first": .string(first.iso), "last": .string(last.iso), "count": .int(partial.count),
                "why": "Read from a file that leaves out groups under 5 people, so they count too few. Atlas replaces them if Apple still has the full one.",
            ]
        }
        if let month = periodTotals(kind) { object["longerFile"] = month }
        return .object(object)
    }

    /// The newest month's (or week's) totals from Apple's own file, for a
    /// report without daily rows; never added to daily numbers.
    private func periodTotals(_ kind: AppleReportKind) -> JSONValue? {
        guard !reports.hasRows(kind), let numbers = dataset.periods.numbers.first(where: { !($0.reports[kind.rawValue] ?? []).isEmpty }) else { return nil }
        let records = (numbers.reports[kind.rawValue] ?? []).map { ReportRecord(kind: kind, fact: $0) }
        var object: [String: JSONValue] = ["name": .string(numbers.name), "period": AnalyticsMCPJSON.period(numbers.period)]
        // Devices can be in several rows, so they aren't added up.
        for measure in kind.measures where measure != .uniqueDevices { object[measure.rawValue] = .int(records.total(measure)) }
        return .object(object)
    }

    /// Said beside every split by page, campaign or referrer.
    static let detailedNote = """
    Rows by product page and campaign come from Apple's Detailed files, which leave out groups under 5 people and add noise of \
    about ±2 to the rest, so they add up to less than `all`; everything else counts everyone.
    """

    /// The reason a report's tool has nothing to say, for MCPToolError.
    func noRows(_ kind: AppleReportKind) -> String {
        switch status(kind) {
        case .sentEmpty: "Apple sent \(app.name)'s \(kind.title) report, but it has no rows yet."
        case let .noData(reason):
            "Apple has made no \(kind.title) report for \(app.name): \(reason.detail) It isn't late; it comes once there's enough to count."
        case .weeklyOrMonthlyOnly:
            "Apple made only weekly or monthly \(kind.title) reports for \(app.name): too few people a day for a daily one."
        case .notListed:
            "Apple doesn't list a \(kind.title) report for \(app.name)'s request."
        case .waiting, .notAsked, .ready:
            "Apple hasn't sent \(app.name)'s \(kind.title) report yet. It comes with the same request as the funnel's; the first one usually takes 1 to 2 days after it's asked for."
        }
    }

    /// The last `days` days ending on the newest day any newer report has.
    func reportsPeriod(days: Int) -> AnalyticsPeriod? {
        AppleReportKind.allCases.compactMap { reports.lastDay($0) }.max().map { AnalyticsPeriod(ending: $0, length: days) }
    }

    static func outcome(_ outcome: ComparisonOutcome?) -> JSONValue {
        guard let outcome else { return .null }
        return switch outcome {
        case .tooFew: "tooFewToTell"
        case .same: "aboutTheSame"
        case .higher(.sure): "higherSure"
        case .higher(.fairlySure): "higherFairlySure"
        case .lower(.sure): "lowerSure"
        case .lower(.fairlySure): "lowerFairlySure"
        }
    }

    static func subscribers(_ counts: SubscriberCounts, average: Double? = nil) -> JSONValue {
        [
            "trials": .int(counts.trials), "paid": .int(counts.paid), "trialsEnded": .int(counts.trialsEnded),
            "trialToPaid": AnalyticsMCPJSON.rate(counts.trialToPaid(average: average)),
        ]
    }

    static func afterDownload(_ numbers: AfterDownloadNumbers) -> JSONValue {
        [
            "installs": .int(numbers.installs), "deletions": .int(numbers.deletions),
            "deletedWithin30Days": AnalyticsMCPJSON.rate(numbers.deletedWithin30),
            "sessions": .int(numbers.sessions),
            "sessionsPerWeekPerDevice": numbers.sessionsPerWeek.map { .double(($0 * 10).rounded() / 10) } ?? .null,
            "widgetDevices": .int(numbers.widgetDevices),
        ]
    }
}
