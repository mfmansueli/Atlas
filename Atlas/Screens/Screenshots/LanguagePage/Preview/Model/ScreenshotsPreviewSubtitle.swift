//
//  ScreenshotsPreviewSubtitle.swift
//  Atlas
//

import Foundation

/// The line under Preview's "On the App Store": the language, the device in
/// view and which page it shows, "English (U.S.) · iPhone · as people see
/// it now" or "… · with the suggestions".
struct ScreenshotsPreviewSubtitle: Hashable, Sendable {
    let localeName: String
    let deviceName: String
    let showsSuggested: Bool

    init(locale: StoreLocale, device: DeviceSpec.Device, showsSuggested: Bool) {
        localeName = locale.name
        deviceName = device.spec.shortName
        self.showsSuggested = showsSuggested
    }

    var text: String {
        showsSuggested
            ? String(
                localized: "\(localeName) · \(deviceName) · with the suggestions",
                comment: "kind:label · Preview sheet's subtitle: language · device · the page with what waits in Review & Push"
            )
            : String(
                localized: "\(localeName) · \(deviceName) · as people see it now",
                comment: "kind:label · Preview sheet's subtitle: language · device · the page as it is live"
            )
    }
}
