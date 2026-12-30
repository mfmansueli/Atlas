//
//  PeriodArchiveTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

@Suite("Analytics · Apple's weekly and monthly files")
struct PeriodArchiveTests {
    private func day(_ iso: String) -> AnalyticsDay {
        AnalyticsDay(iso: iso) ?? AnalyticsDay(number: 0)
    }

    private func visits(_ first: String, _ referrer: String, _ views: Int) -> EngagementFact {
        var fact = EngagementFact(day: day(first), territory: "US", source: "Web Referrer", device: "iPhone", page: "Default product page", referrer: referrer)
        fact.pageViews = views
        return fact
    }

    private func batch(_ id: String, processing: String, _ facts: [EngagementFact]) -> PeriodBatch {
        .engagement(id, kind: .engagement, granularity: .monthly, processing: day(processing), facts: facts)
    }

    private func archive(_ batches: [PeriodBatch], failure: AppleErrorCopy? = nil, remaining: Int = 0) -> PeriodArchive {
        var archive = PeriodArchive()
        archive.apply(
            PeriodDownload(batches: batches, failure: failure, remaining: remaining), looking: [.weekly, .monthly], now: day("2026-11-05").date
        )
        return archive
    }

    @Test func oneFileCanHoldSeveralMonths() throws {
        let archive = archive([batch("a", processing: "2026-11-05", [visits("2026-09-01", "reddit.com", 9), visits("2026-10-01", "reddit.com", 14)])])
        #expect(archive.numbers.map(\.name) == ["October", "September"])
        #expect(archive.newest(.monthly)?.pageFacts.map(\.pageViews) == [14])
        #expect(try #require(archive.newest(.monthly)).period.length == 31)
    }

    @Test func aCorrectedFileReplacesTheMonthAndIsntAdded() {
        let first = batch("a", processing: "2026-11-05", [visits("2026-10-01", "reddit.com", 14)])
        let corrected = batch("b", processing: "2026-11-08", [visits("2026-10-01", "reddit.com", 16)])
        #expect(archive([corrected, first]).newest(.monthly)?.pageFacts.map(\.pageViews) == [16])
        #expect(archive([first, corrected]).newest(.monthly)?.pageFacts.map(\.pageViews) == [16])
    }

    @Test func eachCountryAndDeviceAddUpToThePagesRow() {
        var ipad = visits("2026-10-01", "reddit.com", 6)
        ipad.device = "iPad"
        let archive = archive([batch("a", processing: "2026-11-05", [visits("2026-10-01", "reddit.com", 8), ipad])])
        #expect(archive.newest(.monthly)?.pageFacts.map(\.pageViews) == [14])
    }

    @Test func aFinishedLookWaitsForTheNextFile() {
        let done = archive([])
        #expect(done.due(at: day("2026-11-05").date).isEmpty)
        #expect(done.due(at: day("2026-11-06").date).contains(.monthly), "the rest of the month's files may still come")
        var later = done
        later.apply(PeriodDownload(), looking: [.weekly, .monthly], now: day("2026-11-09").date)
        #expect(!later.due(at: day("2026-11-12").date).contains(.monthly))
        #expect(later.due(at: day("2026-12-05").date).contains(.monthly))
    }

    @Test func aLookThatDidntFinishIsMadeAgain() {
        let limited = AppleErrorCopy(summary: "Some reports didn’t load.", details: nil)
        #expect(archive([], failure: limited).due(at: day("2026-11-05").date) == [.weekly, .monthly])
        #expect(archive([], remaining: 12).due(at: day("2026-11-05").date) == [.weekly, .monthly])
    }

    @Test func leftOutCountriesLeaveTheReportsThatNameOne() {
        var values = Array(repeating: "", count: AppleReportKind.purchases.dimensions.count)
        values[AppleReportKind.purchases.dimensions.count - 1] = "IT"
        let batch = PeriodBatch(
            instanceID: "p", granularity: .monthly, processing: day("2026-11-05"),
            content: .report(.purchases, isDetailed: false, [ReportFact(day: day("2026-10-01"), values: values, counts: [3, 900])])
        )
        let archive = archive([batch])
        #expect(archive.numbers.first?.reports["purchases"]?.count == 1)
        #expect(archive.leavingOut(["IT"]).numbers.first?.reports["purchases"]?.isEmpty == true)
    }
}
