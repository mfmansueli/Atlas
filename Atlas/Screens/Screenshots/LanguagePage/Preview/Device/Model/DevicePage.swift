//
//  DevicePage.swift
//  Atlas
//

import Foundation

/// An app's App Store page on its own device, as Preview draws it: now, or
/// after the push.
struct DevicePage: Hashable, Sendable {
    var texts: DevicePageTexts
    var shots: [DevicePageShot]
    /// The screenshots are the primary language's, as this one has none.
    var isBorrowed = false

    /// "App Store page on Apple Watch. Quiet Timer, A timer for your wrist,
    /// 4.7 stars, 1,204 ratings".
    func accessibilityText(on platform: DevicePagePlatform, rating: DevicePageRating) -> String {
        let facts = [texts.name, texts.subtitle, rating.accessibilityText ?? ""].filter { !$0.isEmpty }
        return "\(platform.pageTitle). \(facts.joined(separator: ", "))"
    }
}
