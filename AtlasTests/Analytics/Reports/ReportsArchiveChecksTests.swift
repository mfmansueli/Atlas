//
//  ReportsArchiveChecksTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What a check of the newer reports keeps: when it ran, the weekly and
/// monthly instances of a report with no daily one, and which reports are
/// still on their way.
@Suite("Analytics · Newer reports checks")
struct ReportsArchiveChecksTests {
    private static let day: TimeInterval = 86400
    private static let first = Date(timeIntervalSince1970: 1_795_392_000)
    private static let everyReport = Dictionary(uniqueKeysWithValues: AppleReportKind.allCases.map { ($0, 0) })

    private func checked(_ checks: [Double], weeklyOrMonthly: [AppleReportKind: Int] = [:]) -> ReportsArchive {
        var archive = ReportsArchive()
        for after in checks {
            archive.apply(
                ReportsDownload(listed: Self.everyReport, weeklyOrMonthly: weeklyOrMonthly), now: Self.first.addingTimeInterval(after * Self.day)
            )
        }
        return archive
    }

    @Test func aCheckKeepsWhenItRan() {
        let archive = checked([0, 6])
        #expect(archive.firstChecked == Self.first)
        #expect(archive.lastChecked == Self.first.addingTimeInterval(6 * Self.day))
        #expect(archive.isPastFirstReports)
        #expect(!checked([0, 1]).isPastFirstReports)
        #expect(!ReportsArchive().isPastFirstReports)
    }

    @Test func weeklyOrMonthlyInstancesAreKeptPerReport() {
        let archive = checked([0], weeklyOrMonthly: [.installs: 2])
        #expect(archive.progress(.installs).weeklyOrMonthly == 2)
        #expect(archive.progress(.sessions).weeklyOrMonthly == nil)
        #expect(archive.progress(.installs).isListed)
    }

    @Test func pendingStopsOnceTheFirstReportsWereDue() {
        let now = Self.first.addingTimeInterval(1 * Self.day)
        #expect(checked([0]).pending(asked: Self.first, sellsSubscriptions: true, now: now).count == AppleReportKind.allCases.count)
        let later = Self.first.addingTimeInterval(6 * Self.day)
        #expect(checked([0, 6]).pending(asked: Self.first, sellsSubscriptions: true, now: later).isEmpty)
    }

    @Test func theRequestDayIsAskedNotTheFirstCheck() {
        // Alba: asked Nov 18, Atlas first read these reports Nov 23.
        let asked = Self.first.addingTimeInterval(-5 * Self.day)
        let status = checked([0]).status(.sessions, asked: asked, sellsSubscriptions: true, now: Self.first)
        guard case let .waiting(shown, _) = status else {
            Issue.record("Still waiting the day of the first check, got \(status)")
            return
        }
        #expect(shown == asked)
    }

    /// Alba's file as Atlas wrote it on Nov 23, before `lastChecked` and
    /// `weeklyOrMonthly`: it still reads.
    @Test func aFileFromBeforeTheseFieldsStillReads() throws {
        let json = """
        {"processed":{},"progress":{"widgets":{"instances":0,"isListed":true,"rows":0},\
        "crashes":{"isListed":true,"rows":0,"instances":0}},"instanceIDs":[],"firstChecked":"2026-11-23T00:12:55Z","facts":{}}
        """
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let archive = try decoder.decode(ReportsArchive.self, from: Data(json.utf8))
        #expect(archive.lastChecked == nil)
        #expect(archive.progress(.crashes).isListed)
        #expect(archive.progress(.crashes).weeklyOrMonthly == nil)
        // No check since the fields came: still waited for, not called late.
        #expect(archive.status(.crashes, asked: nil, sellsSubscriptions: true, now: .now).isWaiting)
    }
}
