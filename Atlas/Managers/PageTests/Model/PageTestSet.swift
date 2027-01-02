//
//  PageTestSet.swift
//  Atlas
//

import Foundation

/// A version's own screenshots or App Previews on one device, in one
/// language or in all of them.
struct PageTestSet: Codable, Hashable, Sendable {
    /// Nil is every language without files of its own.
    var locale: String?
    var displayType: ScreenshotDisplayType
    var media: ProductPageMedia
    var files: [ProductPageScreenshotsPush.File]

    /// Whether `other` fills the same place on the page.
    func hasSamePlace(as other: PageTestSet) -> Bool {
        locale == other.locale && displayType == other.displayType && media == other.media
    }
}
