//
//  ScreenshotsContext+Family.swift
//  Atlas
//

import Foundation

/// What the app runs on, from its versions on App Store Connect.
extension ScreenshotsContext {
    var family: AppScreenshotFamily {
        if isVisionVersion { return .vision }
        if isMacVersion { return .mac }
        return isWatchOnly ? .watch : .iOS
    }

    /// Whether the app can have `display`'s screenshots: iPhone's and
    /// iPad's with an iOS version, the others with their own version or
    /// watch app. Whether an iOS app runs on iPad isn't known here.
    func mayTake(_ display: ScreenshotDisplayType) -> Bool {
        switch display {
        case .iPhone, .iPhoneDuo, .iPad: family.hasIPhoneAndIPad
        case .mac: hasMacVersion || isMacVersion
        case .visionPro: hasVisionVersion || isVisionVersion
        case .watch: hasWatchApp || isWatchOnly
        case .appleTV: false
        }
    }
}
