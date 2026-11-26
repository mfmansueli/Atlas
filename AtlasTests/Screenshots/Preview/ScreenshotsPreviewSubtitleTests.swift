//
//  ScreenshotsPreviewSubtitleTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// The line under Preview's "On the App Store" (board 93A): the language,
/// the device's short name, and which page it shows.
@MainActor
@Suite("Screenshots Preview subtitle")
struct ScreenshotsPreviewSubtitleTests {
    @Test func nowSaysAsPeopleSeeItNow() {
        let subtitle = ScreenshotsPreviewSubtitle(locale: .englishUS, device: .iPhone, showsSuggested: false)
        #expect(subtitle.text == "English (U.S.) · iPhone · as people see it now")
    }

    @Test func suggestedSaysWithTheSuggestions() {
        let subtitle = ScreenshotsPreviewSubtitle(locale: .englishUS, device: .iPhone, showsSuggested: true)
        #expect(subtitle.text == "English (U.S.) · iPhone · with the suggestions")
    }

    @Test func itNamesTheLanguageInView() {
        let subtitle = ScreenshotsPreviewSubtitle(locale: .german, device: .iPhone, showsSuggested: false)
        #expect(subtitle.text == "German · iPhone · as people see it now")
    }

    @Test(arguments: [
        (DeviceSpec.Device.iPad, "iPad"),
        (.mac, "Mac"),
        (.visionPro, "Vision Pro"),
        (.watch, "Apple Watch"),
    ])
    func itNamesTheDeviceByItsShortName(device: DeviceSpec.Device, name: String) {
        let subtitle = ScreenshotsPreviewSubtitle(locale: .french, device: device, showsSuggested: true)
        #expect(subtitle.text == "French · \(name) · with the suggestions")
    }

    @Test func bothIPhoneDuoDisplaysAreIPhoneDuo() {
        let outer = ScreenshotsPreviewSubtitle(locale: .englishUS, device: .iPhoneDuoOuter, showsSuggested: false)
        let inner = ScreenshotsPreviewSubtitle(locale: .englishUS, device: .iPhoneDuoInner, showsSuggested: false)
        #expect(outer.text == "English (U.S.) · iPhone Duo · as people see it now")
        #expect(inner.text == outer.text)
    }
}
