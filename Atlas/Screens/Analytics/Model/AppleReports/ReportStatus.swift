//
//  ReportStatus.swift
//  Atlas
//

import Foundation

/// Where one of Apple's newer reports stands for one app, in the words
/// Reports from Apple shows.
///
/// Apple makes an instance of a report only for a day, week or month with
/// enough data: the App Usage reports (crashes, installs, sessions) need
/// at least 5 people who share analytics, widget rows need 5 devices, and
/// the subscription, retention and web preview reports need something to
/// count. A report Apple lists with no instance past the first 1 to 2
/// days isn't late: it has had nothing to report. (Apple's "Downloading
/// Analytics Reports" and "Protecting user privacy in report data".)
enum ReportStatus: Hashable, Sendable {
    case ready(through: AnalyticsDay)
    /// Apple sent instances with no rows Atlas keeps.
    case sentEmpty
    /// Asked, and the first reports aren't due yet (or no check since).
    case waiting(asked: Date, expectedBy: Date)
    case notAsked
    /// Checked after the first reports were due: Apple made weekly or
    /// monthly totals, no daily ones (`PeriodArchive` keeps them).
    case weeklyOrMonthlyOnly
    /// Checked after the first reports were due: Apple doesn't list this
    /// report for the app's request.
    case notListed
    /// Apple lists the report and made no instance: nothing to report.
    case noData(Reason)

    /// Why Apple made no instance, by Apple's rules for the report.
    enum Reason: String, Hashable, Sendable, CaseIterable {
        /// App Usage reports: fewer than 5 people who share analytics a day.
        case underFiveUsers
        /// App Crashes: fewer than 5 such people had a crash.
        case underFiveCrashing
        /// Widget rows need 5 devices.
        case underFiveDevices
        case noSubscriptions
        case noSubscriptionActivity
        case noActiveSubscriptions
        case noRetentionViews
        case noWebVisits
        case noPurchases
    }

    /// The first reports come 1 to 2 days after the request.
    static let firstReportDays = 2

    /// `asked` is the request's day; the 1 to 2 days count from it, or from
    /// Atlas's first check when that came later (an app asked before
    /// Atlas read these reports gets the same days).
    static func make(
        _ kind: AppleReportKind, progress: ReportProgress, asked: Date?, firstChecked: Date? = nil, lastChecked: Date?,
        sellsSubscriptions: Bool, now: Date
    ) -> ReportStatus {
        if progress.rows > 0, let last = progress.lastDay { return .ready(through: last) }
        if progress.instances > 0 { return .sentEmpty }
        if kind.needsSubscriptions, !sellsSubscriptions { return .noData(.noSubscriptions) }
        guard let asked else { return .notAsked }
        let start = max(asked, firstChecked ?? asked)
        let expectedBy = start.addingTimeInterval(Double(firstReportDays) * 86400)
        // Only a check made after the due day says Apple made nothing.
        guard let lastChecked, AnalyticsDay(lastChecked) > AnalyticsDay(expectedBy), AnalyticsDay(now) > AnalyticsDay(expectedBy) else {
            return .waiting(asked: asked, expectedBy: expectedBy)
        }
        if (progress.weeklyOrMonthly ?? 0) > 0 { return .weeklyOrMonthlyOnly }
        guard progress.isListed else { return .notListed }
        return .noData(reason(kind))
    }

    static func reason(_ kind: AppleReportKind) -> Reason {
        switch kind {
        case .crashes: .underFiveCrashing
        case .installs, .sessions: .underFiveUsers
        case .widgets: .underFiveDevices
        case .subscriptionEvents: .noSubscriptionActivity
        case .subscriptionStates: .noActiveSubscriptions
        case .retention: .noRetentionViews
        case .webPreview: .noWebVisits
        case .purchases: .noPurchases
        }
    }

    var isReady: Bool {
        if case .ready = self { return true }
        return false
    }

    /// Apple may still send the first reports.
    var isWaiting: Bool {
        if case .waiting = self { return true }
        return false
    }

    /// The Status column.
    func text(for kind: AppleReportKind) -> String {
        switch self {
        case let .ready(through):
            String(localized: "Ready · through \(AnalyticsText.day(through.date))") + (kind.isSample ? String(localized: " · a sample") : "")
        case .sentEmpty:
            String(localized: "Apple sent this report empty", comment: "kind:sheet-body")
        case let .waiting(asked, expectedBy):
            String(localized: "Asked \(AnalyticsText.day(asked)) — expected by \(AnalyticsText.day(expectedBy))", comment: "kind:sheet-title")
        case .notAsked:
            String(localized: "Not asked yet")
        case .weeklyOrMonthlyOnly:
            String(localized: "Weekly or monthly only: too few people a day", comment: "kind:status · Reports from Apple")
        case .notListed:
            String(localized: "Apple hasn’t made this one for this app", comment: "kind:status · Reports from Apple")
        case let .noData(reason):
            reason.text
        }
    }

    /// Apple's rule behind the status, on hover.
    var detail: String? {
        switch self {
        case .ready, .sentEmpty, .notAsked: nil
        case .waiting:
            String(localized: "Apple makes the first reports 1 to 2 days after the request. Atlas checks daily.", comment: "kind:tooltip · Reports from Apple")
        case .weeklyOrMonthlyOnly:
            String(localized: "Apple made weekly or monthly totals for this report, no daily ones.", comment: "kind:tooltip · Reports from Apple")
        case .notListed:
            String(localized: "Apple doesn’t list this report for the app’s request.", comment: "kind:tooltip · Reports from Apple")
        case let .noData(reason):
            reason.detail
        }
    }
}

extension ReportStatus.Reason {
    /// The Status column: what's missing, and why.
    var text: String {
        switch self {
        case .underFiveUsers:
            String(localized: "No data yet: under 5 users a day", comment: "kind:status · Reports from Apple")
        case .underFiveCrashing:
            String(localized: "No crashes reported: under 5 users a day", comment: "kind:status · Reports from Apple")
        case .underFiveDevices:
            String(localized: "No data: under 5 devices added a widget", comment: "kind:status · Reports from Apple")
        case .noSubscriptions:
            String(localized: "Not made: the app sells no subscriptions", comment: "kind:status · Reports from Apple")
        case .noSubscriptionActivity:
            String(localized: "No data yet: no trials, starts or renewals", comment: "kind:status · Reports from Apple")
        case .noActiveSubscriptions:
            String(localized: "No data yet: no active subscriptions", comment: "kind:status · Reports from Apple")
        case .noRetentionViews:
            String(localized: "No data yet: no retention messages seen", comment: "kind:status · Reports from Apple")
        case .noWebVisits:
            String(localized: "No data yet: no apps.apple.com visits counted", comment: "kind:status · Reports from Apple")
        case .noPurchases:
            String(localized: "No data yet: nothing sold", comment: "kind:status · Reports from Apple")
        }
    }

    /// Apple's rule, on hover.
    var detail: String {
        switch self {
        case .underFiveUsers:
            String(
                localized: "Apple makes this report only for days at least 5 people who share analytics used the app.",
                comment: "kind:tooltip · Reports from Apple"
            )
        case .underFiveCrashing:
            String(
                localized: "Apple makes this report only for days at least 5 people who share analytics had a crash.",
                comment: "kind:tooltip · Reports from Apple"
            )
        case .underFiveDevices:
            String(localized: "Apple leaves out widget rows with fewer than 5 devices.", comment: "kind:tooltip · Reports from Apple")
        case .noSubscriptions:
            String(localized: "This report counts subscriptions, and the app sells none.", comment: "kind:tooltip · Reports from Apple")
        case .noSubscriptionActivity, .noActiveSubscriptions:
            String(localized: "Apple makes this report only for days with subscriptions to count.", comment: "kind:tooltip · Reports from Apple")
        case .noRetentionViews:
            String(
                localized: "Apple makes this report only for days someone sees a retention message while canceling.",
                comment: "kind:tooltip · Reports from Apple"
            )
        case .noWebVisits:
            String(
                localized: "Apple makes this report only for days people open the app’s page on apps.apple.com.",
                comment: "kind:tooltip · Reports from Apple"
            )
        case .noPurchases:
            String(localized: "Apple makes this report only for days someone buys the app or something in it.", comment: "kind:tooltip · Reports from Apple")
        }
    }
}
