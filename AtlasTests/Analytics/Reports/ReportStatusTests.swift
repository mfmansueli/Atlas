//
//  ReportStatusTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Reports from Apple's Status column follows Apple's rules: a report
/// with no instance is waited for only until the first reports are due;
/// after that Apple has had nothing to report (Alba, asked Nov 18, still
/// "expected by" on Nov 29 was the bug).
@Suite("Analytics · Reports from Apple status")
struct ReportStatusTests {
    private static let day: TimeInterval = 86400
    /// Nov 18, 2026, 23:07 UTC: Alba's request.
    private static let asked = Date(timeIntervalSince1970: 1_795_043_253)

    private func listed(instances: Int = 0, rows: Int = 0, lastDay: AnalyticsDay? = nil, weeklyOrMonthly: Int? = nil) -> ReportProgress {
        ReportProgress(isListed: true, instances: instances, rows: rows, lastDay: lastDay, weeklyOrMonthly: weeklyOrMonthly)
    }

    private func status(
        _ kind: AppleReportKind, _ progress: ReportProgress, asked: Date? = Self.asked, firstChecked: Date? = nil,
        checkedAfter: Double? = 11, sells: Bool = true, nowAfter: Double = 11
    ) -> ReportStatus {
        ReportStatus.make(
            kind, progress: progress, asked: asked, firstChecked: firstChecked,
            lastChecked: checkedAfter.map { Self.asked.addingTimeInterval($0 * Self.day) }, sellsSubscriptions: sells,
            now: Self.asked.addingTimeInterval(nowAfter * Self.day)
        )
    }

    // MARK: - Waiting

    @Test func beforeTheDueDayItIsWaited() {
        let state = status(.sessions, listed(), checkedAfter: 1, nowAfter: 1)
        #expect(state == .waiting(asked: Self.asked, expectedBy: Self.asked.addingTimeInterval(2 * Self.day)))
        #expect(state.isWaiting)
        #expect(!state.isReady)
    }

    @Test func withoutACheckAfterTheDueDayItIsStillWaited() {
        #expect(status(.sessions, listed(), checkedAfter: 1, nowAfter: 11).isWaiting)
        #expect(status(.sessions, listed(), checkedAfter: nil, nowAfter: 11).isWaiting)
    }

    @Test func anAppAskedBeforeAtlasReadTheseReportsGetsTheSameDays() {
        // Asked in May; Atlas first looked on day 10 and checked again on day 11.
        let first = Self.asked.addingTimeInterval(10 * Self.day)
        let state = status(.crashes, listed(), firstChecked: first, checkedAfter: 11, nowAfter: 11)
        #expect(state == .waiting(asked: Self.asked, expectedBy: first.addingTimeInterval(2 * Self.day)))
    }

    @Test func notAskedSaysSo() {
        #expect(status(.installs, listed(), asked: nil) == .notAsked)
    }

    // MARK: - Nothing to report

    @Test func aReportStillEmptyAfterTheDueDayHadNothingToReport() {
        #expect(status(.sessions, listed()) == .noData(.underFiveUsers))
        #expect(status(.installs, listed()) == .noData(.underFiveUsers))
        #expect(status(.crashes, listed()) == .noData(.underFiveCrashing))
        #expect(status(.widgets, listed()) == .noData(.underFiveDevices))
        #expect(status(.subscriptionEvents, listed()) == .noData(.noSubscriptionActivity))
        #expect(status(.subscriptionStates, listed()) == .noData(.noActiveSubscriptions))
        #expect(status(.retention, listed()) == .noData(.noRetentionViews))
        #expect(status(.webPreview, listed()) == .noData(.noWebVisits))
        #expect(status(.purchases, listed()) == .noData(.noPurchases))
        // Nothing to do with subscriptions: a paid app has it too.
        #expect(status(.purchases, listed(), sells: false) == .noData(.noPurchases))
    }

    @Test func albaIsNoLongerExpectedFourDaysLate() {
        // Alba on Nov 29: every newer report listed, none with an instance.
        for kind in AppleReportKind.allCases {
            let state = status(kind, listed())
            #expect(!state.isWaiting, "\(kind) isn't late")
            #expect(!state.text(for: kind).contains("expected by"))
        }
    }

    @Test func subscriptionReportsForAnAppThatSellsNoneAreNotMade() {
        for kind in [AppleReportKind.retention, .subscriptionEvents, .subscriptionStates] {
            #expect(status(kind, listed(), checkedAfter: 0, sells: false, nowAfter: 0) == .noData(.noSubscriptions))
        }
        #expect(status(.sessions, listed(), checkedAfter: 0, sells: false, nowAfter: 0).isWaiting)
    }

    @Test func weeklyOrMonthlyInstancesAreNamed() {
        #expect(status(.installs, listed(weeklyOrMonthly: 2)) == .weeklyOrMonthlyOnly)
        #expect(status(.installs, listed(weeklyOrMonthly: 0)) == .noData(.underFiveUsers))
    }

    @Test func aReportAppleDoesntListIsNamed() {
        #expect(status(.webPreview, ReportProgress()) == .notListed)
    }

    // MARK: - Sent

    @Test func instancesWithRowsAreReady() {
        let last = AnalyticsDay(Self.asked).adding(8)
        #expect(status(.sessions, listed(instances: 4, rows: 30, lastDay: last)) == .ready(through: last))
        #expect(status(.sessions, listed(instances: 4, rows: 30, lastDay: last)).isReady)
    }

    @Test func instancesWithoutRowsAreSentEmpty() {
        #expect(status(.retention, listed(instances: 3)) == .sentEmpty)
        #expect(status(.retention, listed(instances: 3), sells: false) == .sentEmpty)
    }

    // MARK: - Words

    @Test func everyReasonHasAShortStatusAndAWhy() {
        for reason in ReportStatus.Reason.allCases {
            #expect(!reason.text.isEmpty)
            #expect(reason.text.split(separator: " ").count <= 8, "\(reason) fits the Status column")
            #expect(reason.detail.count <= 110, "\(reason)'s why is one line")
        }
    }

    @Test func theUsageReasonNamesApplesFivePeopleRule() {
        #expect(ReportStatus.noData(.underFiveUsers).text(for: .sessions) == "No data yet: under 5 users a day")
        #expect(ReportStatus.noData(.underFiveUsers).detail?.contains("at least 5 people") == true)
    }

    @Test func aSampleReportSaysSoWhenReady() {
        let last = AnalyticsDay(Self.asked)
        #expect(ReportStatus.ready(through: last).text(for: .sessions).hasSuffix(" · a sample"))
        #expect(!ReportStatus.ready(through: last).text(for: .retention).hasSuffix(" · a sample"))
    }
}
