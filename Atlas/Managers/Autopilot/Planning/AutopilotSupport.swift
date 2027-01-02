//
//  AutopilotSupport.swift
//  Atlas
//

import Foundation

/// What the app runs on and in, for a new plan: the devices beyond iPhone
/// (from the project's report; on App Store Connect, a visionOS or macOS
/// version or a build with a watch app; or live screenshots of them) and
/// the languages it supports that the App Store page doesn't have yet.
struct AutopilotSupport: Hashable, Sendable {
    /// An iPhone or iPad app, or one only for Mac, Apple Vision Pro or
    /// Apple Watch.
    var family: AppScreenshotFamily = .iOS
    var devices: Set<ScreenshotDisplayType> = []
    var newLocaleCodes: [String] = []

    static let none = AutopilotSupport()

    /// From the project's report, App Store Connect and what's live. An
    /// app without an iOS version has only the platforms App Store Connect
    /// has versions of, whatever its project says: screenshots of another
    /// device would have no version to go on.
    @MainActor
    static func make(
        family: AppScreenshotFamily = .iOS,
        profile: AppSupportProfile?,
        declined: Set<String>,
        storeLocales: [String],
        hasVisionVersion: Bool,
        hasWatchApp: Bool = false,
        hasMacVersion: Bool = false,
        live: LiveScreenshots
    ) -> AutopilotSupport {
        var devices: Set<ScreenshotDisplayType> = family.hasIPhoneAndIPad ? Set(profile?.devices.map(\.displayType) ?? []) : [family.mainDisplay]
        if hasVisionVersion { devices.insert(.visionPro) }
        if hasWatchApp { devices.insert(.watch) }
        if hasMacVersion { devices.insert(.mac) }
        if family.hasIPhoneAndIPad {
            let liveDevices = Set(live.screenshotSets.filter { !$0.screenshots.isEmpty }.map(\.displayType))
            for display in [ScreenshotDisplayType.iPhoneDuo, .mac, .watch, .visionPro] where liveDevices.contains(display) {
                devices.insert(display)
            }
        }
        let new = (profile?.languagesMissing(from: storeLocales) ?? []).compactMap(\.storeLocale?.code).filter { !declined.contains($0) }
        return AutopilotSupport(family: family, devices: devices, newLocaleCodes: new)
    }
}
