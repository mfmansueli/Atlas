//
//  RenewalOffTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Who turned renewal off, from the Subscription State report's Auto-Renew
/// Status: people, never a rate.
@Suite("Analytics · subscribers who turned renewal off")
struct RenewalOffTests {
    typealias Rows = ReportsTestData

    private func state(_ grouping: String, _ metric: String, renews: String?, _ count: Int, back: Int = 0) -> ReportFact {
        Rows.fact(back, [grouping, metric, "Pro Monthly", "", "", "", "", "", "US"] + (renews.map { [$0] } ?? []), [count])
    }

    private func report(_ states: [ReportFact]) throws -> LifecycleReport {
        let event = Rows.event(3, grouping: "Offer Starts", subType: "Free Trial Starts", count: 5)
        let archive = Rows.archive([.subscriptionEvents: [event], .subscriptionStates: states])
        return try #require(LifecycleReport.make(archive, period: AnalyticsPeriod(ending: Rows.last, length: 28)))
    }

    @Test func onlyActiveSubscribersCount() throws {
        let renewal = try report([
            state("Paid plans", "Full price", renews: "Auto-renew on", 8),
            state("Paid plans", "Full price", renews: "Auto-renew off", 2),
            state("Subscription offers", "Free trials", renews: "Auto-renew off", 1),
            state("Billing issue", "Billing retry", renews: "Auto-renew off", 7),
            state("Churned", "Voluntarily churned", renews: "", 40),
        ]).renewalOff
        #expect(renewal == LifecycleReport.RenewalOff(count: 3, active: 11, day: Rows.last))
    }

    @Test func onlyTheNewestDayCounts() throws {
        let renewal = try report([
            state("Paid plans", "Full price", renews: "Auto-renew off", 9, back: 1), state("Paid plans", "Full price", renews: "Auto-renew on", 9),
        ]).renewalOff
        #expect(renewal?.count == 0)
    }

    @Test func aFileReadBeforeTheColumnSaysNothing() throws {
        #expect(try report([state("Paid plans", "Full price", renews: nil, 12)]).renewalOff == nil)
    }
}
