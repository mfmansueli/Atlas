//
//  ScreenshotsViewModel+Displays.swift
//  Atlas
//

import Foundation

extension ScreenshotsViewModel {
    /// The sets the template lays out for this app: iPhone, iPhone Duo and
    /// iPad, and Mac when the app runs there; only its own device for an app
    /// made for Mac, Apple Vision Pro or Apple Watch alone.
    var renderedDisplays: [ScreenshotDisplayType] {
        guard context.family.hasIPhoneAndIPad else { return [context.family.mainDisplay] }
        return ScreenshotDisplayType.standard + (runsOnMac ? [.mac] : [])
    }

    /// The app has a macOS version, Mac captures or Mac screenshots live.
    var runsOnMac: Bool {
        context.hasMacVersion || document?.captures.hasCaptures(on: .mac) == true || live.hasScreenshots(on: .mac)
    }

    /// The display a page asked for `display` shows: that one, or the app's
    /// own for iPhone or iPad when the app isn't on them. What's live there
    /// still shows.
    func shownDisplay(_ display: ScreenshotDisplayType) -> ScreenshotDisplayType {
        let isShown = context.family.hasIPhoneAndIPad || !display.isStandard || live.hasScreenshots(on: display)
        return isShown ? display : context.family.mainDisplay
    }

    /// Goes back to the app's own device when the one in view is one the
    /// version open can't have and has nothing on.
    func leaveMissingDevice() {
        guard !context.mayTake(displayType), !pageDisplays.contains(displayType) else { return }
        viewState.selection = nil
        viewState.device = context.family.mainDevice
    }
}
