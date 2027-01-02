//
//  ScreenshotRestorePage.swift
//  Atlas
//

import Foundation

/// One language's screenshots on one device in a restore: what comes back
/// and what comes off for it. Nothing in either when what was kept is on the
/// App Store page already.
struct ScreenshotRestorePage: Identifiable, Hashable, Sendable {
    var locale: StoreLocale
    var displayType: ScreenshotDisplayType
    /// Whether the push kept any of this language's on the device.
    var hasKept: Bool
    var comesBack: [ScreenshotBackupImage]
    var comesOff: [LiveScreenshot]

    var id: String { "\(locale.code)|\(displayType.rawValue)" }
}
