//
//  OverviewNumbersBuilderTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// README-DS §19: three numbers in plain words. A number that couldn't be
/// read, or that chance would move, never shows as 0.
@Suite("Overview · numbers")
struct OverviewNumbersBuilderTests {
    private static let first = Date(timeIntervalSince1970: 1_793_923_200) // Nov 6, 2026

    private func builder(_ change: (inout OverviewNumberFacts) -> Void = { _ in }) -> OverviewNumbersBuilder {
        var facts = OverviewNumberFacts(first: Self.first, last: Self.first.addingTimeInterval(22 * 86400))
        facts.downloads = 24
        facts.searchDownloads = 12
        facts.search = .init(rate: 0.07, before: 0.14, change: "the new screenshots")
        facts.trials = 0
        change(&facts)
        return OverviewNumbersBuilder(facts: facts, appName: "Alba")
    }

    private func tile(_ kind: OverviewNumberTileContent.Kind, _ change: (inout OverviewNumberFacts) -> Void = { _ in }) throws -> OverviewNumberTileContent {
        try #require(builder(change).tiles.first { $0.kind == kind })
    }

    @Test func theBoardsThreeNumbers() {
        let tiles = builder().tiles
        #expect(tiles.map(\.kind) == [.downloads, .pageOpens, .trials])
        #expect(tiles.map(\.value) == ["24", "7%", "0 of 24"])
        #expect(tiles[0].caption == "Half came from App Store search")
        #expect(tiles[1].oldValue == "14%")
        #expect(tiles[1].warning == "Fell by half")
        #expect(tiles[1].caption == "since the new screenshots")
        #expect(tiles[2].caption == "people who downloaded Alba")
        #expect(tiles.map(\.tab) == [.overview, .afterChanges, .subscriptions])
        #expect(tiles.allSatisfy { !$0.isQuiet })
    }

    @Test func fewDownloadsAreTooEarlyForARate() throws {
        let early: (inout OverviewNumberFacts) -> Void = {
            $0.downloads = 6
            $0.isNew = true
        }
        #expect(try tile(.downloads, early).value == "6")
        #expect(try tile(.downloads, early).caption == "Your first ones")
        for kind in [OverviewNumberTileContent.Kind.pageOpens, .trials] {
            let tile = try tile(kind, early)
            #expect(tile.value == "Too early")
            #expect(tile.caption == "Shows after about 20 downloads")
            #expect(tile.isQuiet)
        }
        #expect(builder(early).period.hasPrefix("Since "))
        #expect(!builder().period.hasPrefix("Since "))
    }

    @Test func aNumberThatCouldntBeReadIsNeverAZero() throws {
        for tile in builder({ $0.downloads = nil }).tiles {
            #expect(tile.value == OverviewNumberTileContent.unread)
            #expect(tile.isQuiet)
            #expect(tile.accessibilityText.contains("No number yet"))
        }
        #expect(try tile(.trials) { $0.canReadSales = false }.caption == "Atlas can’t read your sales yet")
        #expect(try tile(.trials) { $0.trials = nil }.value == OverviewNumberTileContent.unread)
        #expect(try tile(.pageOpens) { $0.search = nil }.value == OverviewNumberTileContent.unread)
    }

    @Test func aRateThatDidntMoveHasNoOldValue() throws {
        let same = try tile(.pageOpens) { $0.search = .init(rate: 0.07, before: nil, change: nil) }
        #expect(same.oldValue == nil)
        #expect(same.warning == nil)
        #expect(same.caption == "of people who saw Alba in App Store search")
        #expect(same.tab == .breakDown)
        let rounded = try tile(.pageOpens) { $0.search = .init(rate: 0.071, before: 0.069, change: nil) }
        #expect(rounded.oldValue == nil, "7% → 7% isn't a change")
    }

    @Test func goingUpIsWordsWithoutAWarning() throws {
        let doubled = try tile(.pageOpens) { $0.search = .init(rate: 0.14, before: 0.07, change: nil) }
        #expect(doubled.warning == nil)
        #expect(doubled.caption == "Doubled in 28 days")
        let better = try tile(.pageOpens) { $0.search = .init(rate: 0.1, before: 0.08, change: "the new subtitle") }
        #expect(better.caption == "Went up since the new subtitle")
        let fell = try tile(.pageOpens) { $0.search = .init(rate: 0.1, before: 0.12, change: nil) }
        #expect(fell.warning == "Fell")
    }

    @Test func withoutASubscriptionTheresNoTrialNumber() {
        #expect(builder { $0.sellsSubscriptions = false }.tiles.map(\.kind) == [.downloads, .pageOpens])
    }

    @Test func voiceOverReadsTheNameTheChangeAndWhy() throws {
        #expect(try tile(.pageOpens).accessibilityText
            == "Opened the page from search. From 14% to 7%. Fell by half since the new screenshots")
    }
}
