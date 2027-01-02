//
//  TwoPathDayTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What the balloon over a bar of "Downloads per day" says.
@Suite("Analytics · one day of downloads")
struct TwoPathDayTests {
    /// Wednesday, December 16, 2026.
    private func day(page: Int = 62, straight: Int = 35, isArriving: Bool = false, adding days: Int = 0) throws -> TwoPathDay {
        let date = try #require(AnalyticsDay(iso: "2026-12-16"))
        return TwoPathDay(day: date.adding(days), fromPage: page, straight: straight, isArriving: isArriving)
    }

    @Test func itSaysHowManyAndWhichWay() throws {
        let day = try day()
        #expect(day.totalText == "97 downloads")
        #expect(day.note == nil)
        #expect(day.balloon.spoken == "\(day.day.spokenTitle), 97 downloads, from the page 62, straight from search results 35.")
    }

    /// Apple's day, whatever the Mac's time zone: west of Greenwich,
    /// midnight UTC is still the day before.
    @Test func theTitleIsApplesDay() throws {
        let day = try day()
        #expect(day.balloon.title.contains("16"))
        #expect(AnalyticsDay(day.day.date.addingTimeInterval(86399)) == day.day, "The whole column is the same day")
    }

    @Test func oneAndNoneReadAsWords() throws {
        #expect(try day(page: 1, straight: 0).totalText == "1 download")
        let empty = try day(page: 0, straight: 0)
        #expect(empty.totalText == "No downloads")
        #expect(empty.balloon.spoken == "\(empty.day.spokenTitle), No downloads.")
    }

    @Test func aDayStillArrivingSaysItCanGrow() throws {
        let day = try day(isArriving: true)
        #expect(day.note == "Apple can still add to this day.")
        #expect(day.balloon.spoken.hasSuffix("Apple can still add to this day."))
    }

    /// Read before Atlas counted downloads without a page: all of them
    /// would read as from the page.
    @Test func aDayWithoutTheSplitDoesNotInventOne() throws {
        var day = try day(page: 97, straight: 0)
        day.saysWhichWay = false
        #expect(!day.showsWays)
        #expect(day.note == "Atlas can’t tell who opened the page first on this day.")
        #expect(day.balloon.spoken == "\(day.day.spokenTitle), 97 downloads. Atlas can’t tell who opened the page first on this day.")
    }

    @Test func theBalloonHasBothWaysByTheirNamesInTheLegend() throws {
        let balloon = try day().balloon
        #expect(balloon.value == "97 downloads")
        #expect(balloon.rows.map(\.name) == [TwoPathDay.pageName, TwoPathDay.straightName])
        #expect(balloon.rows.map(\.value) == ["62", "35"])
        #expect(balloon.note == nil)
        #expect(try day(page: 0, straight: 0).balloon.rows.isEmpty, "Nothing to split")
    }
}
