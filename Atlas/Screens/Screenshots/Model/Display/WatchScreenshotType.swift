//
//  WatchScreenshotType.swift
//  Atlas
//

import Foundation

/// App Store Connect's types of Apple Watch screenshot sets. An app has one
/// size in every language (`WatchSizeRule`), and each size has its own set
/// type: a 416 × 496 screenshot goes in the Series 10 set, where the Ultra
/// one refuses it. The types are Apple's (`ScreenshotDisplayType` in the
/// API); which sizes each takes follows App Store Connect Help's models,
/// since the API's specification doesn't say.
enum WatchScreenshotType: String, Codable, Hashable, Sendable, CaseIterable {
    case ultra = "APP_WATCH_ULTRA"
    case series10 = "APP_WATCH_SERIES_10"
    case series7 = "APP_WATCH_SERIES_7"
    case series4 = "APP_WATCH_SERIES_4"
    case series3 = "APP_WATCH_SERIES_3"

    /// The screenshots its set takes, the newest watches' first.
    var sizes: [PixelSize] {
        switch self {
        case .ultra: [PixelSize(width: 422, height: 514), PixelSize(width: 410, height: 502)]
        case .series10: [PixelSize(width: 416, height: 496)]
        case .series7: [PixelSize(width: 396, height: 484)]
        case .series4: [PixelSize(width: 368, height: 448)]
        case .series3: [PixelSize(width: 312, height: 390)]
        }
    }

    /// The set a screenshot of `size` goes in; nil for a size no watch has.
    init?(size: PixelSize) {
        guard let type = Self.allCases.first(where: { $0.sizes.contains(size) }) else { return nil }
        self = type
    }

    /// The set the template's Apple Watch screenshots go in: they're made at
    /// the device's main size.
    static var rendered: WatchScreenshotType {
        WatchScreenshotType(size: ScreenshotDisplayType.watch.defaultPixelSize) ?? .ultra
    }
}
