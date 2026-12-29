//
//  EngagementArchiveTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

@Suite("Analytics · the facts kept on this Mac")
struct EngagementArchiveTests {
    private let day = AnalyticsDay(number: 20000)

    private func fact(_ day: AnalyticsDay, impressions: Int = 0, views: Int = 0, downloads: Int = 0) -> EngagementFact {
        var fact = EngagementFact(day: day, territory: "US", source: "App Store Search", device: "iPhone")
        fact.impressions = impressions
        fact.pageViews = views
        fact.downloads = downloads
        return fact
    }

    private func batch(_ id: String, _ kind: EngagementReportKind, processed: Int, _ facts: [EngagementFact], detailed: Bool = false) -> EngagementBatch {
        EngagementBatch(instanceID: id, kind: kind, isDetailed: detailed, processing: day.adding(processed), facts: facts)
    }

    @Test func theTwoReportsMeetInOneFact() {
        var archive = EngagementArchive()
        archive.apply([
            batch("e1", .engagement, processed: 1, [fact(day, impressions: 100, views: 8)]),
            batch("d1", .downloads, processed: 1, [fact(day, downloads: 3)]),
        ])
        #expect(archive.facts.count == 1)
        #expect(archive.facts[0].impressions == 100)
        #expect(archive.facts[0].pageViews == 8)
        #expect(archive.facts[0].downloads == 3)
        #expect(archive.instanceIDs == ["e1", "d1"])
        #expect(archive.lastDay == day)
    }

    @Test func aLaterFileReplacesADaysNumbersInsteadOfAddingToThem() {
        var archive = EngagementArchive()
        archive.apply([batch("e1", .engagement, processed: 1, [fact(day, impressions: 100, views: 8)])])
        archive.apply([batch("d1", .downloads, processed: 1, [fact(day, downloads: 3)])])
        // Apple reprocessed the day: more impressions, and downloads stay.
        archive.apply([batch("e2", .engagement, processed: 3, [fact(day, impressions: 130, views: 9)])])
        #expect(archive.facts.count == 1)
        #expect(archive.facts[0].impressions == 130)
        #expect(archive.facts[0].pageViews == 9)
        #expect(archive.facts[0].downloads == 3)
        // An older file arriving late changes nothing.
        archive.apply([batch("e0", .engagement, processed: 0, [fact(day, impressions: 1, views: 1)])])
        #expect(archive.facts[0].impressions == 130)
    }

    @Test func detailedFilesOnlyFeedTheProductPages() {
        var archive = EngagementArchive()
        var page = fact(day, impressions: 50, views: 5)
        page.page = "Prompts"
        archive.apply([batch("x", .engagement, processed: 1, [page], detailed: true)])
        #expect(archive.facts.isEmpty)
        #expect(archive.pageFacts.count == 1)
        #expect(archive.pageFacts[0].page == "Prompts")
        #expect(archive.pageFacts[0].territory.isEmpty)
    }

    @Test func daysOlderThanTheWindowAreDropped() {
        var archive = EngagementArchive()
        archive.apply([batch("old", .engagement, processed: 1, [fact(day.adding(-EngagementArchive.keptDays - 5), impressions: 9)])])
        archive.apply([batch("new", .engagement, processed: 2, [fact(day, impressions: 10)])])
        #expect(archive.facts.map(\.day) == [day])
    }

    @Test func theArchiveSurvivesAFile() throws {
        var archive = EngagementArchive()
        archive.apply([batch("e1", .engagement, processed: 1, [fact(day, impressions: 100, views: 8)])])
        let data = try JSONEncoder().encode(archive)
        #expect(try JSONDecoder().decode(EngagementArchive.self, from: data) == archive)
    }

    // MARK: - Get taps and the older reader

    @Test func aReprocessedDayReplacesItsTapsToo() {
        var first = fact(day, impressions: 100)
        first.getTapsFromResults = 9
        first.mediaViews = 2
        var later = fact(day, impressions: 120)
        later.getTapsFromResults = 11
        var archive = EngagementArchive()
        archive.apply([batch("e1", .engagement, processed: 1, [first])])
        archive.apply([batch("e2", .engagement, processed: 3, [later])])
        #expect(archive.facts.count == 1)
        #expect(archive.facts[0].getTapsFromResults == 11)
        #expect(archive.facts[0].mediaViews == 0)
    }

    @Test func aFactWithOnlyTapsIsKept() {
        var taps = fact(day)
        taps.getTapsOnPage = 3
        var archive = EngagementArchive()
        archive.apply([batch("e1", .engagement, processed: 1, [taps])])
        #expect(archive.facts.map(\.getTapsOnPage) == [3])
    }

    @Test func factsSavedBeforeTheTapsDecodeAsZero() throws {
        let saved = #"{"facts":[{"d":20000,"t":"US","s":"App Store Search","v":"iPhone","p":"","i":100,"w":8,"n":3,"r":0}],"#
            + #""pageFacts":[],"processed":{"engagement|false|20000":20001},"instanceIDs":["e1"]}"#
        var archive = try JSONDecoder().decode(EngagementArchive.self, from: Data(saved.utf8))
        #expect(archive.facts[0].impressions == 100)
        #expect(archive.facts[0].getTapsFromResults == 0)
        #expect(archive.reader == nil)
        #expect(archive.daysWithoutInputs.isEmpty)
        // An older reader's archive: read Apple's files again, and say
        // which days have no taps until then.
        let rereads = archive.rereadForNewerReader()
        #expect(rereads)
        #expect(archive.instanceIDs.isEmpty)
        #expect(archive.reader == EngagementArchive.currentReader)
        #expect(archive.daysWithoutInputs == [day])
        #expect(archive.facts[0].impressions == 100)
        let rereadsAgain = archive.rereadForNewerReader()
        #expect(!rereadsAgain)
        // Both reports read again: the day has its taps.
        var tapped = fact(day, impressions: 100, views: 8)
        tapped.getTapsFromResults = 4
        archive.apply([batch("e1", .engagement, processed: 1, [tapped])])
        #expect(archive.daysWithoutInputs == [day])
        archive.apply([batch("d1", .downloads, processed: 1, [fact(day, downloads: 3)])])
        #expect(archive.daysWithoutInputs.isEmpty)
        #expect(archive.facts[0].getTapsFromResults == 4)
    }

    @Test func aNewArchiveUsesTheCurrentReader() {
        var archive = EngagementArchive()
        let rereads = archive.rereadForNewerReader()
        #expect(!rereads)
        archive.apply([batch("e1", .engagement, processed: 1, [fact(day, impressions: 1)])])
        #expect(archive.daysWithoutInputs.isEmpty)
    }
}
