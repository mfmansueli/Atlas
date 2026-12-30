//
//  ScreenshotPlacement.swift
//  Atlas
//

import Foundation

/// Where a screenshot of the App Asset Library is: the image it shows and
/// the group of devices it's in. The placement's own ID is the screenshot's.
struct ScreenshotPlacement: Codable, Hashable, Sendable {
    /// `appAssetLibraryImages`.
    var imageID: String
    var group: String

    /// The placement type of an App Store screenshot.
    static let type = "APP_SCREENSHOT"
    /// The asset category that type takes.
    static let category = "APP_SCREENSHOTS_AND_PREVIEWS"
}
