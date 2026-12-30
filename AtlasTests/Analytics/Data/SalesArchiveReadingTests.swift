//
//  SalesArchiveReadingTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

@Suite("Analytics · the days of sales already read")
struct SalesArchiveReadingTests {
    private let today = AnalyticsTestData.through

    private func download(_ days: [AnalyticsDay] = [], missing: [AnalyticsDay] = [], events: [SubscriptionEventFact] = []) -> SalesDownload {
        SalesDownload(days: days, events: events, missingDays: missing)
    }

    @Test func aReportThatIsntThereYetIsAskedForAgain() {
        var archive = SalesArchive()
        let yesterday = today.adding(-1)
        archive.apply(download(missing: [yesterday]), today: today)
        #expect(archive.needsReading(yesterday))
        archive.apply(download(missing: [yesterday]), today: today.adding(SalesArchive.settledAfterDays))
        #expect(!archive.needsReading(yesterday), "old enough: nothing happened that day")
    }

    @Test func aMissingReportKeepsWhatWasReadBefore() {
        var archive = SalesArchive()
        let day = today.adding(-2)
        archive.apply(download([day], events: [AnalyticsTestData.event(.trialStart, 3, back: 2)]), today: today)
        archive.apply(download(missing: [day]), today: today)
        #expect(archive.events.reduce(0) { $0 + $1.quantity } == 3)
    }

    @Test func daysAnOlderAtlasReadCountUntilTheyAreReadAgain() {
        let day = today.adding(-10)
        var archive = SalesArchive()
        archive.events = [AnalyticsTestData.event(.paidFromTrial, 5, back: 10)]
        archive.days = [day.number]
        archive.reader = nil
        let rereads = archive.rereadForNewerReader()
        #expect(rereads)
        #expect(archive.needsReading(day))
        #expect(archive.events.count == 1)
        archive.apply(download([day], events: [AnalyticsTestData.event(.billingRetry, 5, back: 10)]), today: today)
        #expect(!archive.needsReading(day))
        #expect(archive.events.map(\.kind) == [.billingRetry])
        let rereadsAgain = archive.rereadForNewerReader()
        #expect(!rereadsAgain, "only once")
    }

    @Test func salesDaysArePacific() {
        // 06:00 UTC on Nov 11 is still Nov 10 in Los Angeles.
        let moment = Date(timeIntervalSince1970: Double(20767 + 1) * 86400 + 6 * 3600)
        #expect(AnalyticsDay(moment).number == 20768)
        #expect(AnalyticsDay.pacific(moment).number == 20767)
    }

    @Test @MainActor func yesterdayIsDueOnlyAfterEightInTheMorningPacific() {
        // Nov 11, 2026, 15:00 UTC is 7:00 in Los Angeles; 17:00 is 9:00.
        let day = Double(20767 + 1) * 86400
        #expect(AnalyticsStore.newestSalesDay(at: Date(timeIntervalSince1970: day + 15 * 3600)).number == 20766)
        #expect(AnalyticsStore.newestSalesDay(at: Date(timeIntervalSince1970: day + 17 * 3600)).number == 20767)
    }
}
