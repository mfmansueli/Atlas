//
//  ScreenshotPlanInput.swift
//  Atlas
//

import Foundation

/// Everything a screenshot push plan is derived from, for one app.
struct ScreenshotPlanInput: Sendable {
    var appID: StoreApp.ID
    var appName: String
    var document: ScreenshotsDocument
    var live: LiveScreenshots
    var context: ScreenshotsContext
    /// Every App Store locale, in App Store Connect's order.
    var locales: [StoreLocale] = StoreLocaleCatalog.all
    var fonts: ScreenshotFontCatalog = .standard
    /// The App Store ratings the template's laurels and badges must match.
    var ratings: StoreRatings = .unchecked
    /// The version the push creates for the images, when the one open is on
    /// the App Store: the next one written on this Mac. Nil: the number
    /// after it.
    var nextVersion: NewAppVersion?
    /// The languages the version on the App Store doesn't have, whose page
    /// waits in Review & Push for the next one: the change that makes each,
    /// by App Store Connect code.
    var nextPages: [String: PendingChange.ID] = [:]
    /// Discards and restores waiting.
    var state = ScreenshotPushState()

    /// The queued page `locale`'s images wait for: the push creates it with
    /// the next version. Nil when they need none, or there's none.
    func nextPage(for locale: StoreLocale, displayType: ScreenshotDisplayType) -> PendingChange.ID? {
        guard takesNewPages(displayType), context.localizationID(for: locale, displayType: displayType) == nil else { return nil }
        return nextPages[locale.code]
    }

    /// Which of Apple Watch's sets `locale`'s images go in: their size's, or
    /// the live one's when nothing is added; nil on other devices.
    func watchType(for locale: StoreLocale, displayType: ScreenshotDisplayType) -> WatchScreenshotType? {
        guard displayType == .watch else { return nil }
        return document.watchType(locale: locale.code, live: live) ?? live.set(locale: locale.code, displayType: .watch)?.watchSetType ?? .ultra
    }

    /// An image left out because its language isn't on the version.
    func withoutPage(_ cell: ScreenshotCellKey, locale: StoreLocale) -> ScreenshotPlanExclusion {
        ScreenshotPlanExclusion(
            appID: appID, cell: cell, localeName: locale.name, failedCheck: nil, goesWithPage: takesNewPages(cell.displayType)
        )
    }

    /// The device's images go in a version the push creates, which takes
    /// new languages in the same push.
    private func takesNewPages(_ displayType: ScreenshotDisplayType) -> Bool {
        context.startsNextVersion && context.followsVersion(displayType)
    }

    var snapshot: ScreenshotsSnapshot {
        ScreenshotsSnapshot(
            document: document, live: live, primaryLocale: context.primaryLocale, locales: locales, version: context.version, fonts: fonts,
            ratings: ratings, family: context.family
        )
    }
}
