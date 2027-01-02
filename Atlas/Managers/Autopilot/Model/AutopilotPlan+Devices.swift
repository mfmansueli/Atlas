//
//  AutopilotPlan+Devices.swift
//  Atlas
//

import Foundation

/// The device a plan is made around, and which devices have screens of their
/// own in it. An iPhone app's set is iPhone's and iPad's; a Mac app's is the
/// Mac's; an app only for Apple Vision Pro has no iPhone screen its windows
/// could follow, so the set is its own.
extension AutopilotPlan {
    /// The device the set's screens are captured on first: iPhone when it's
    /// planned, else the first one that takes the set; Apple Watch when it's
    /// the only one. Plans from before have iPhone.
    var mainDisplay: ScreenshotDisplayType {
        if displayTypes.contains(.iPhone) { return .iPhone }
        return displayTypes.first(where: takesSetScreens) ?? displayTypes.first ?? .iPhone
    }

    /// `display` shows the set's screens, with the set's captions. Apple
    /// Vision Pro does only when no other device takes them.
    func takesSetScreens(_ display: ScreenshotDisplayType) -> Bool {
        guard display.hasOwnScreens else { return true }
        return display == .visionPro && displayTypes.contains(.visionPro) && displayTypes.allSatisfy(\.hasOwnScreens)
    }

    /// The planned devices with screens of their own.
    var ownScreenDisplays: [ScreenshotDisplayType] {
        displayTypes.filter { !takesSetScreens($0) }
    }

    /// The planned devices whose screenshots carry the set's captions as
    /// slots of it: what the language checks measure. iPhone apps' Apple
    /// Vision Pro windows repeat captions that are checked on iPhone.
    var captionedDisplays: [ScreenshotDisplayType] {
        displayTypes.filter { takesSetScreens($0) && $0.hasCaptions }
    }

    /// Whether `display` can't be turned off: iPhone in an iPhone app's
    /// plan, the last device in any other.
    func mustPlan(_ display: ScreenshotDisplayType) -> Bool {
        display == .iPhone || displayTypes == [display]
    }

    /// Apple Watch alone: its screenshots are the captures themselves, with
    /// no caption, frame or background, so there's no look to choose and no
    /// text to write.
    var showsOnlyCaptures: Bool {
        makesScreenshots && !displayTypes.isEmpty && !displayTypes.contains(where: \.hasCaptions)
    }

    /// Every capture is made on this Mac, with no simulator.
    var capturesOnlyOnMac: Bool {
        !runDisplays.isEmpty && runDisplays.allSatisfy { $0 == .mac }
    }
}
