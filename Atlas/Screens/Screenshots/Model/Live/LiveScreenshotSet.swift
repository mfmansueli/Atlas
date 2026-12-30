//
//  LiveScreenshotSet.swift
//  Atlas
//

import Foundation

/// One `appScreenshotSet`: a locale's screenshots for one display type, in
/// App Store order.
struct LiveScreenshotSet: Codable, Hashable, Sendable, Identifiable {
    var id: String
    var locale: String
    var displayType: ScreenshotDisplayType
    var screenshots: [LiveScreenshot]

    /// The ID Atlas gives a localization's screenshots in the App Asset
    /// Library, which has no sets.
    static func libraryID(_ localizationID: String) -> String {
        "library:\(localizationID)"
    }

    /// The screenshots still in a set of the old type, on a device whose
    /// new ones go in the App Asset Library: a push moves them there.
    var oldTypeScreenshots: [LiveScreenshot] {
        displayType.libraryDisplayClass == nil ? [] : screenshots.filter { $0.placement == nil }
    }

    func screenshot(slot: Int) -> LiveScreenshot? {
        screenshots.indices.contains(slot) ? screenshots[slot] : nil
    }
}
