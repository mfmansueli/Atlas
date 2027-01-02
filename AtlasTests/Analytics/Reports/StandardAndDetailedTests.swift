//
//  StandardAndDetailedTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Totals count everyone (Apple's Standard files); the Detailed ones, which
/// leave out groups under 5 people, only split by page, campaign and referrer.
@Suite("Analytics · counting everyone")
struct StandardAndDetailedTests {
    typealias Rows = ReportsTestData

    private func batch(_ id: String, detailed: Bool, day back: Int = 2, page: String = "", count: Int, processed: Int = 0) -> ReportBatch {
        ReportBatch(
            instanceID: id, kind: .installs, isDetailed: detailed, processing: Rows.last.adding(processed),
            facts: [Rows.install(back, page: page, count: count)]
        )
    }

    private func archive(_ batches: [ReportBatch]) -> ReportsArchive {
        var archive = ReportsArchive()
        archive.apply(ReportsDownload(batches: batches, listed: [.installs: 2]), now: Rows.last.date)
        return archive
    }

    private var installs: (ReportsArchive) -> Int {
        { $0.records(.installs).total() }
    }

    @Test func theTotalIsTheStandardFilesAndTheSplitTheDetailedOnes() {
        let archive = archive([batch("s", detailed: false, count: 12), batch("d", detailed: true, page: "Mood", count: 7)])
        #expect(installs(archive) == 12)
        #expect(installs(archive.byPage) == 7)
        #expect(archive.byPage.records(.installs).first?[.page] == "Mood")
        #expect(archive.detailedOnlyDays(.installs).isEmpty)
    }

    /// Saved by an Atlas that read only the Detailed files.
    private var older: ReportsArchive {
        var archive = archive([batch("old", detailed: false, page: "Mood", count: 7), batch("older", detailed: false, day: 90, page: "Mood", count: 5)])
        archive.reader = nil
        archive.rereadForNewerReader()
        return archive
    }

    @Test func daysFromTheOlderReaderStayAndSaySo() {
        #expect(installs(older) == 12)
        #expect(older.detailedOnlyDays(.installs).count == 2)
        #expect(installs(older.byPage) == 12)
        #expect(older.records(.installs).allSatisfy { $0[.page].isEmpty })
        #expect(older.instanceIDs.isEmpty, "every file is read again")
    }

    @Test func theStandardFileReplacesItsDayAndLeavesTheOnesAppleNoLongerHas() {
        var archive = older
        archive.apply(ReportsDownload(batches: [batch("s", detailed: false, count: 11)], listed: [.installs: 2]), now: Rows.last.date)
        #expect(installs(archive) == 11 + 5)
        #expect(archive.detailedOnlyDays(.installs) == [Rows.last.adding(-90)])
        #expect(archive.detailedOnlyDays(.installs, in: AnalyticsPeriod(ending: Rows.last, length: 28)).isEmpty)
        #expect(installs(archive.byPage) == 12, "the split by page is untouched")
    }

    @Test func aLaterFileReplacesADayInEitherVariant() {
        let archive = archive([
            batch("s1", detailed: false, count: 12), batch("s2", detailed: false, count: 13, processed: 1),
            batch("d2", detailed: true, page: "Mood", count: 8, processed: 1), batch("d1", detailed: true, page: "Mood", count: 7),
        ])
        #expect(installs(archive) == 13)
        #expect(installs(archive.byPage) == 8)
    }

    private func saved(_ archive: ReportsArchive) throws -> [String: Any] {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return try #require(JSONSerialization.jsonObject(with: encoder.encode(archive)) as? [String: Any])
    }

    private func read(_ file: [String: Any]) throws -> ReportsArchive {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(ReportsArchive.self, from: JSONSerialization.data(withJSONObject: file))
    }

    /// `#expect` can't call what changes the archive itself.
    private func reread(_ archive: inout ReportsArchive) -> Bool {
        archive.rereadForNewerReader()
    }

    /// The next launch downloads only what's new.
    @Test func aSavedFileKeepsItsSplitAndIsNotReadAgain() throws {
        let before = archive([batch("s", detailed: false, count: 12), batch("d", detailed: true, page: "Mood", count: 7)])
        var after = try read(saved(before))
        #expect(!reread(&after))
        #expect(after.instanceIDs == ["s", "d"])
        #expect(installs(after) == 12)
        #expect(installs(after.byPage) == 7)

        var marked = try read(saved(older))
        #expect(!reread(&marked))
        #expect(marked.detailedOnlyDays(.installs).count == 2, "the days that leave people out still say so")
    }

    /// As Atlas wrote it until Jan 1, 2027: no split, no reader, no marks.
    @Test func aFileSavedWithoutItsSplitKeepsItsTotalsAndIsReadOnceMore() throws {
        var file = try saved(archive([
            batch("s", detailed: false, count: 12), batch("d", detailed: true, page: "Mood", count: 7), batch("s0", detailed: false, day: 90, count: 5),
        ]))
        for key in ["detailed", "reader", "detailedTotals"] { file[key] = nil }
        // A day whose file is only known to have been the Detailed one.
        var processed = try #require(file["processed"] as? [String: Any])
        for key in processed.keys where key.hasSuffix("|\(Rows.last.adding(-90).number)") { processed[key] = nil }
        file["processed"] = processed

        var after = try read(file)
        #expect(reread(&after))
        #expect(after.instanceIDs.isEmpty)
        #expect(installs(after) == 12 + 5)
        #expect(after.detailedOnlyDays(.installs) == [Rows.last.adding(-90)])
        #expect(installs(after.byPage) == 0, "everyone's rows aren't taken for a page's")
        #expect(!reread(&after))

        after.apply(
            ReportsDownload(batches: [batch("s", detailed: false, count: 12), batch("d", detailed: true, page: "Mood", count: 7)], listed: [.installs: 2]),
            now: Rows.last.date
        )
        #expect(installs(after) == 12 + 5)
        #expect(installs(after.byPage) == 7)
    }

    @Test func aReportInOneVariantHasNoSplit() {
        #expect(!AppleReportKind.crashes.namesPages)
        #expect(AppleReportKind.subscriptionEvents.namesPages)
        #expect(AppleReportKind.purchases.namesPages)
    }
}
