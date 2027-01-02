//
//  WatchScreenshotTypeTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// App Store Connect has an Apple Watch set per size: all of them are read
/// as Apple Watch, and one size is shown when a language has several.
@Suite("Apple Watch's set types")
struct WatchScreenshotTypeTests {
    private static func set(_ locale: String, _ type: WatchScreenshotType, count: Int = 1) -> LiveScreenshotSet {
        LiveScreenshotSet(
            id: "\(locale)-\(type.rawValue)", locale: locale, displayType: .watch,
            screenshots: (0..<count).map { LiveScreenshot(id: "\(locale)-\(type.rawValue)-\($0)", fileName: "w.png", pixelSize: type.sizes.first) },
            watchType: type
        )
    }

    @Test(arguments: [
        (422, 514, WatchScreenshotType.ultra), (410, 502, .ultra), (416, 496, .series10), (396, 484, .series7),
        (368, 448, .series4), (312, 390, .series3),
    ])
    func aSizeHasItsOwnSet(width: Int, height: Int, type: WatchScreenshotType) {
        #expect(WatchScreenshotType(size: PixelSize(width: width, height: height)) == type)
    }

    @Test func everySizeTheDeviceTakesHasASet() {
        let sizes = DeviceSpec.acceptedSizes(for: .watch)
        #expect(Set(sizes) == Set(WatchScreenshotType.allCases.flatMap(\.sizes)))
        #expect(WatchScreenshotType(size: PixelSize(width: 1320, height: 2868)) == nil)
        #expect(WatchScreenshotType.rendered == .ultra)
    }

    @Test(arguments: WatchScreenshotType.allCases)
    func everyTypeIsAppleWatch(type: WatchScreenshotType) {
        #expect(ScreenshotDisplayType(apiValue: type.rawValue) == .watch)
    }

    @Test func otherTypesReadAsBefore() {
        #expect(ScreenshotDisplayType(apiValue: "APP_IPHONE_67") == .iPhone)
        #expect(ScreenshotDisplayType(apiValue: "APP_IPHONE_61") == nil)
    }

    @Test func aLanguageWithSeveralShowsTheSizeMostHave() {
        let live = LiveScreenshots(screenshotSets: [
            Self.set("en-US", .ultra), Self.set("en-US", .series7), Self.set("de-DE", .series7), Self.set("ja", .ultra), Self.set("fr-FR", .series7),
        ])
        #expect(live.set(locale: "en-US", displayType: .watch)?.watchSetType == .series7)
        #expect(live.set(locale: "ja", displayType: .watch)?.watchSetType == .ultra)
        #expect(live.set(locale: "en-US", displayType: .watch, watchType: .ultra)?.id == "en-US-APP_WATCH_ULTRA")
        #expect(live.set(locale: "de-DE", displayType: .watch, watchType: .ultra) == nil)
    }

    @Test func aTieShowsTheNewestWatches() {
        let live = LiveScreenshots(screenshotSets: [Self.set("en-US", .series4), Self.set("en-US", .series10)])
        #expect(live.set(locale: "en-US", displayType: .watch)?.watchSetType == .series10)
    }

    @Test func anEmptySetOfAnotherSizeIsNotFilled() {
        let live = LiveScreenshots(screenshotSets: [Self.set("en-US", .series4, count: 0)])
        #expect(live.emptySet(locale: "en-US", displayType: .watch, watchType: .ultra) == nil)
        #expect(live.emptySet(locale: "en-US", displayType: .watch, watchType: .series4)?.id == "en-US-APP_WATCH_SERIES_4")
    }

    /// Sets saved before the type was kept: the size says it.
    @Test func aSavedSetWithoutATypeStillReads() throws {
        let saved = #"{"id":"s","locale":"en-US","displayType":"APP_WATCH_ULTRA","#
            + #""screenshots":[{"id":"a","fileName":"w.png","pixelSize":{"width":416,"height":496}}]}"#
        let set = try JSONDecoder().decode(LiveScreenshotSet.self, from: Data(saved.utf8))
        #expect(set.watchType == nil)
        #expect(set.watchSetType == .series10)
        let unknown = LiveScreenshotSet(id: "s", locale: "en-US", displayType: .watch, screenshots: [])
        #expect(unknown.watchSetType == .ultra)
        #expect(LiveScreenshotSet(id: "s", locale: "en-US", displayType: .iPhone, screenshots: []).watchSetType == nil)
    }
}
