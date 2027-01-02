//
//  DevicePagePlatform.swift
//  Atlas
//

import Foundation

/// The device whose own App Store page Preview draws (README-DS §31), for
/// an app without an iPhone or iPad version. An app that has one keeps the
/// iPhone page, so it has no value here.
enum DevicePagePlatform: Hashable, Sendable {
    case watch
    case mac
    case vision

    /// The device in view, else the app's main one. Nil for an app with an
    /// iPhone or iPad version.
    init?(family: AppScreenshotFamily, display: ScreenshotDisplayType) {
        guard !family.hasIPhoneAndIPad else { return nil }
        switch (display, family) {
        case (.watch, _): self = .watch
        case (.mac, _): self = .mac
        case (.visionPro, _): self = .vision
        case (_, .mac): self = .mac
        case (_, .vision): self = .vision
        default: self = .watch
        }
    }

    var display: ScreenshotDisplayType {
        switch self {
        case .watch: .watch
        case .mac: .mac
        case .vision: .visionPro
        }
    }

    /// Apple Watch and Apple Vision Pro show apps in a circle.
    var hasRoundIcon: Bool { self != .mac }

    /// A screenshot in the landscape page's row; the watch page has its own
    /// size (`Metrics.watchPageShot`).
    func shotSize(isSmall: Bool) -> CGSize {
        switch self {
        case .watch: Metrics.watchPageShot
        case .mac: isSmall ? Metrics.macPageShotSmall : Metrics.macPageShot
        case .vision: isSmall ? Metrics.visionPageShotSmall : Metrics.visionPageShot
        }
    }

    var shotRadius: CGFloat {
        switch self {
        case .watch: Metrics.watchPageShotRadius
        case .mac: Metrics.macPageShotRadius
        case .vision: Metrics.visionPageShotRadius
        }
    }

    /// "English (U.S.) · the page people open on Apple Watch".
    func subtitle(localeName: String) -> String {
        switch self {
        case .watch:
            String(
                localized: "\(localeName) · the page people open on Apple Watch",
                comment: "kind:sheet-body · Preview sheet's subtitle, an app only for Apple Watch"
            )
        case .mac:
            String(
                localized: "\(localeName) · the page people open on a Mac",
                comment: "kind:sheet-body · Preview sheet's subtitle, an app only for the Mac"
            )
        case .vision:
            String(
                localized: "\(localeName) · the page people open on Apple Vision Pro",
                comment: "kind:sheet-body · Preview sheet's subtitle, an app only for Apple Vision Pro"
            )
        }
    }

    /// What VoiceOver calls the page.
    var pageTitle: String {
        switch self {
        case .watch: String(localized: "App Store page on Apple Watch", comment: "kind:accessibility-label")
        case .mac: String(localized: "App Store page on a Mac", comment: "kind:accessibility-label")
        case .vision: String(localized: "App Store page on Apple Vision Pro", comment: "kind:accessibility-label")
        }
    }
}
