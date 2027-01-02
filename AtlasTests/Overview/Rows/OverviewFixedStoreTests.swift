//
//  OverviewFixedStoreTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// A row fixed on the Overview stays as a checkmark until a later check
/// finds the same thing again.
@MainActor
@Suite("Overview · fixed rows")
struct OverviewFixedStoreTests {
    private typealias Support = OverviewTestSupport

    private func report(_ risks: [ReviewRisk], minutes: Double) -> ReviewRiskReport {
        ReviewRiskReport(
            appID: Support.appID, appName: "Alba", checkedAt: Support.now.addingTimeInterval(minutes * 60), versionString: "1.2.2", risks: risks,
            notChecked: []
        )
    }

    @Test func onlyALaterCheckThatFindsItAgainTakesTheCheckmarkAway() {
        let store = OverviewFixedStore()
        let risk = Support.whatsNewRisk()
        store.add(OverviewRiskText.whatsNewFixed(riskID: risk.id, version: "1.2.2", count: 3), for: Support.appID, at: Support.now)
        #expect(store.rows(for: Support.appID, report: nil).count == 1)
        #expect(store.rows(for: Support.appID, report: report([risk], minutes: -5)).count == 1, "that check ran before the fix")
        #expect(store.rows(for: Support.appID, report: report([], minutes: 5)).count == 1)
        #expect(store.rows(for: Support.appID, report: report([risk], minutes: 5)).isEmpty)
        #expect(store.rows(for: "other", report: nil).isEmpty)
    }

    /// A change in Review & Push is checked without reading the app again:
    /// that run is the later one, whenever Apple was read.
    @Test func aRunOverReviewAndPushAfterTheFixCountsAsLater() {
        let store = OverviewFixedStore()
        let risk = Support.whatsNewRisk()
        store.add(OverviewRiskText.whatsNewFixed(riskID: risk.id, version: "1.2.2", count: 3), for: Support.appID, at: Support.now)
        var again = report([risk], minutes: -5)
        again.updatedAt = Support.now.addingTimeInterval(1)
        #expect(store.rows(for: Support.appID, report: again).isEmpty)
        again.risks = []
        #expect(store.rows(for: Support.appID, report: again).count == 1)
    }

    @Test func fixingItTwiceKeepsOneRowAndUndoRemovesIt() {
        let store = OverviewFixedStore()
        let row = OverviewRowContent.done(id: "risk.a", title: "Fixed", line: nil)
        store.add(row, for: Support.appID)
        store.add(row, for: Support.appID)
        #expect(store.rows(for: Support.appID, report: nil) == [row])
        store.remove(row.id, for: Support.appID)
        #expect(store.rows(for: Support.appID, report: nil).isEmpty)
    }
}
