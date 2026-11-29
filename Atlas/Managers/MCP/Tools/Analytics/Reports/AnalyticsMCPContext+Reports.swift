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
        return .object(object)
    }

    /// The reason a report's tool has nothing to say, for MCPToolError.
    func noRows(_ kind: AppleReportKind) -> String {
        switch status(kind) {
        case .sentEmpty: "Apple sent \(app.name)'s \(kind.title) report, but it has no rows yet."
        case let .noData(reason):
            "Apple has made no \(kind.title) report for \(app.name): \(reason.detail) It isn't late; it comes once there's enough to count."
        case .weeklyOrMonthlyOnly:
            "Apple made only weekly or monthly \(kind.title) reports for \(app.name), and Atlas reads daily ones."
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
