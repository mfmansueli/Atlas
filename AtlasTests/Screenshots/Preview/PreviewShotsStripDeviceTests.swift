//
//  PreviewShotsStripDeviceTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// Preview's row on the Screenshots page shows the device in view (board
/// 93A): that device's set, else the primary language's for it, else an
/// iPhone set as before.
@MainActor
@Suite("PreviewShotsStrip, the device in view")
struct PreviewShotsStripDeviceTests {
    private let english = StoreLocaleCatalog.locale(code: "en-US")!
    private let german = StoreLocaleCatalog.locale(code: "de-DE")!

    private func set(_ id: String, locale: String, display: ScreenshotDisplayType, count: Int = 3) -> LiveScreenshotSet {
        LiveScreenshotSet(
            id: id, locale: locale, displayType: display,
            screenshots: (0..<count).map { LiveScreenshot(id: "\(id).\($0)", fileName: "\(id).\($0).png", pixelSize: nil) }
        )
    }

    @Test func theDeviceInViewComesFirst() {
        let live = LiveScreenshots(screenshotSets: [
            set("iphone", locale: "de-DE", display: .iPhone),
            set("ipad", locale: "de-DE", display: .iPad),
        ])
        let strip = PreviewShotsStrip(live: live, locale: german, primary: english, displayType: .iPad)
        #expect(strip.slots.map(\.id) == ["ipad.0", "ipad.1", "ipad.2"])
        #expect(!strip.isBorrowed)
    }

    @Test func withoutItsOwnTheLanguageBorrowsThePrimaryLanguagesSetForTheDevice() {
        let live = LiveScreenshots(screenshotSets: [
            set("de-iphone", locale: "de-DE", display: .iPhone),
            set("en-ipad", locale: "en-US", display: .iPad),
        ])
        let strip = PreviewShotsStrip(live: live, locale: german, primary: english, displayType: .iPad)
        #expect(strip.slots.first?.id == "en-ipad.0")
        #expect(strip.isBorrowed)
    }

    @Test func aDeviceNobodyHasFallsBackToIPhone() {
        let live = LiveScreenshots(screenshotSets: [
            set("de-mac", locale: "de-DE", display: .mac),
            set("de-iphone", locale: "de-DE", display: .iPhone),
        ])
        let shown = PreviewShotsStrip.shownSet(in: live, locale: german, primary: english, displayType: .watch)
        #expect(shown?.set.id == "de-iphone")
        #expect(shown?.isBorrowed == false)
    }

    @Test func anEmptySetOfTheDeviceDoesntCount() {
        let live = LiveScreenshots(screenshotSets: [
            set("de-ipad", locale: "de-DE", display: .iPad, count: 0),
            set("de-iphone", locale: "de-DE", display: .iPhone),
        ])
        #expect(PreviewShotsStrip.shownSet(in: live, locale: german, primary: english, displayType: .iPad)?.set.id == "de-iphone")
    }

    @Test func withoutADeviceItIsTheIPhoneSetAsBefore() {
        let live = LiveScreenshots(screenshotSets: [
            set("ipad", locale: "en-US", display: .iPad),
            set("iphone", locale: "en-US", display: .iPhone),
        ])
        #expect(PreviewShotsStrip.shownSet(in: live, locale: english, primary: english)?.set.id == "iphone")
        #expect(PreviewShotsStrip(live: live, locale: english, primary: english).slots.first?.id == "iphone.0")
    }
}
