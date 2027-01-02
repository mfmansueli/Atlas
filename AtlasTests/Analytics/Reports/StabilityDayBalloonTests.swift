//
//  StabilityDayBalloonTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What the balloon over a day of the crash chart says.
@Suite("Analytics · one day of crashes")
struct StabilityDayBalloonTests {
    private typealias Rows = ReportsTestData

    private func report(newSessions: Int = 1000) throws -> StabilityReport {
        var sessions: [ReportFact] = []
        var crashes: [ReportFact] = []
        for back in 0..<12 {
            sessions.append(Rows.sessions(back, version: "1.3", sessions: 2000))
            sessions.append(Rows.sessions(back, version: "1.4", sessions: newSessions))
            crashes.append(Rows.crashes(back, version: "1.3", count: 2))
            crashes.append(Rows.crashes(back, version: "1.4", count: 3))
        }
        return try #require(StabilityReport.make(Rows.archive([.sessions: sessions, .crashes: crashes]), now: Rows.last))
    }

    @Test func bothVersionsHaveTheirRateWithItsUnit() throws {
        let report = try report()
        let balloon = try report.balloon(#require(report.days.last))
        #expect(balloon.title == Rows.last.adding(-5).title)
        #expect(balloon.rows.map(\.name) == ["Version 1.4", "Version 1.3"])
        #expect(balloon.value == "\(AnalyticsText.perThousand(3)) per \(AnalyticsText.thousand) sessions", "The newest version's")
        #expect(balloon.rows.map(\.value) == [3.0, 1.0].map(AnalyticsText.perThousand))
        #expect(balloon.note == nil)
    }

    @Test func aDayWithFewSessionsSaysSo() throws {
        let report = try report(newSessions: 20)
        let balloon = try report.balloon(#require(report.days.last))
        #expect(balloon.note == "Under 30 sessions: one crash moves the rate a lot.")
    }

    @Test func aVersionWithoutSessionsThatDayHasNoRate() throws {
        let report = try report()
        let day = StabilityReport.Day(day: Rows.last, latest: nil, previous: 1, previousSessions: 2000)
        #expect(report.balloon(day).value == "No sessions")
        #expect(report.balloon(day).rows.first?.value == "No sessions")
        #expect(report.balloon(day).note == nil)
    }

    @Test func aFirstVersionHasItsNumberOnly() throws {
        var report = try report()
        report.previous = nil
        #expect(try report.balloon(#require(report.days.last)).rows.isEmpty)
    }
}
