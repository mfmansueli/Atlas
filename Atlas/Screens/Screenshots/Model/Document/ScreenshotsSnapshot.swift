//
//  ScreenshotsSnapshot.swift
//  Atlas
//

import Foundation

/// The inputs to the Sets matrix at one moment: the app's document, what's
/// live in App Store Connect, its locales, the version screenshots would
/// go with, the App Store ratings the template's laurels show and are
/// checked against, and the reviews a Reviews slot quotes.
struct ScreenshotsSnapshot: Hashable, Sendable {
    var document: ScreenshotsDocument
    var live: LiveScreenshots
    var primaryLocale: StoreLocale
    /// Every locale a row can show, in App Store Connect's order.
    var locales: [StoreLocale]
    var version: ScreenshotsVersion
    var fonts: ScreenshotFontCatalog = .standard
    var ratings: StoreRatings = .unchecked
    var reviews: StoreReviews = .none
    /// What the app runs on: one made only for Mac, Apple Vision Pro or
    /// Apple Watch has no iPhone or iPad cells, whatever the template can
    /// lay out.
    var family: AppScreenshotFamily = .iOS

    /// The document's devices this app can have.
    var displays: [ScreenshotDisplayType] {
        document.displays.filter { family.hasIPhoneAndIPad || !$0.isStandard }
    }

    /// Whether a set changed by hand counts: not one kept for iPhone or iPad
    /// in an app that isn't on them, which App Store Connect would refuse,
    /// unless it has screenshots there.
    func takesHandSets(on display: ScreenshotDisplayType) -> Bool {
        family.hasIPhoneAndIPad || !display.isStandard || live.hasScreenshots(on: display)
    }

    func locale(code: String) -> StoreLocale? {
        locales.first { $0.code == code } ?? StoreLocaleCatalog.locale(code: code)
    }
}
