//
//  ScreenshotRestoredMessage.swift
//  Atlas
//

import Foundation

/// A restore just queued: the Screenshots page opens on the device and says
/// it ("15 old screenshots are in Review & Push. Nothing was pushed.").
struct ScreenshotRestoredMessage: Hashable, Sendable {
    var appID: StoreApp.ID
    var displayType: ScreenshotDisplayType
    var toast: ToastMessage
}
