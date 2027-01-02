//
//  AppScreenshotFamily.swift
//  Atlas
//

import Foundation

/// What the version open runs on, as its screenshots go: an iPhone or iPad
/// app, or an app made only for Mac, Apple Vision Pro or Apple Watch. Says
/// the device pages and plans start from, and which devices make no sense
/// for it. Pages open the iOS version when there's one
/// (`StorePageVersion.preferred`), so `mac` and `vision` mean there's none.
enum AppScreenshotFamily: String, CaseIterable, Hashable, Sendable {
    case iOS
    case mac
    case vision
    /// An iOS version on App Store Connect whose app is only for Apple Watch.
    case watch

    /// The device its screenshots start from.
    var mainDisplay: ScreenshotDisplayType {
        switch self {
        case .iOS: .iPhone
        case .mac: .mac
        case .vision: .visionPro
        case .watch: .watch
        }
    }

    /// The same in the device menu, where a page starts.
    var mainDevice: DeviceSpec.Device { DeviceSpec.Device(displayType: mainDisplay) }

    /// It has iPhone and iPad screenshots: nothing else does.
    var hasIPhoneAndIPad: Bool { self == .iOS }
}
