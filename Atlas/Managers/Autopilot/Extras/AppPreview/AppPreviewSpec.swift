//
//  AppPreviewSpec.swift
//  Atlas
//

import Foundation

/// Apple's rules for one device's App Preview: its exact size, at most 30
/// frames a second, 15 to 30 seconds long (Atlas aims for 24), at
/// most 500 MB, and the poster frame App Store Connect shows before it
/// plays.
struct AppPreviewSpec: Hashable, Sendable {
    var displayType: ScreenshotDisplayType
    var pixelSize: PixelSize
    var framesPerSecond = 30
    /// The length Atlas cuts to.
    var targetSeconds = 24.0
    var minimumSeconds = 15.0
    var maximumSeconds = 30.0
    /// Where the poster frame is taken.
    var posterSeconds = 5.0
    var maximumBytes: Int64 = 500 * 1024 * 1024

    /// The devices Autopilot makes an App Preview for. Which ones take one the
    /// person already has is in `DeviceSpec.pieces`.
    static let displayTypes: [ScreenshotDisplayType] = [.iPhone, .iPad]

    /// iPhone 6.9″ takes 886 × 1920 (1920 × 886 on its side); iPad 13″
    /// 1200 × 1600 (1600 × 1200), an assumption to check on Apple's
    /// specifications page. Mac and Apple TV take 1920 × 1080 and Apple Vision
    /// Pro 3840 × 2160, landscape only. Nil for every other device.
    static func spec(for display: ScreenshotDisplayType, landscape: Bool) -> AppPreviewSpec? {
        let portrait: PixelSize
        switch display {
        case .iPhone: portrait = PixelSize(width: 886, height: 1920)
        case .iPad: portrait = PixelSize(width: 1200, height: 1600)
        case .mac, .appleTV: return AppPreviewSpec(displayType: display, pixelSize: PixelSize(width: 1920, height: 1080))
        case .visionPro: return AppPreviewSpec(displayType: display, pixelSize: PixelSize(width: 3840, height: 2160))
        default: return nil
        }
        return AppPreviewSpec(displayType: display, pixelSize: landscape ? portrait.rotated : portrait)
    }

    var isLandscape: Bool { pixelSize.isLandscape }

    /// iPhone and iPad take the size upright or turned; the others lie down
    /// only.
    var takesTurned: Bool { displayType == .iPhone || displayType == .iPad }

    /// Whether the device takes a video of `size`.
    func accepts(_ size: PixelSize) -> Bool {
        size == pixelSize || (takesTurned && size == pixelSize.rotated)
    }

    /// The poster frame's time code, HH:MM:SS:FF: "00:00:05:00".
    var posterTimeCode: String {
        let frames = Int((posterSeconds * Double(framesPerSecond)).rounded())
        let fps = max(framesPerSecond, 1)
        let seconds = frames / fps
        return String(format: "%02d:%02d:%02d:%02d", seconds / 3600, seconds / 60 % 60, seconds % 60, frames % fps)
    }

    /// One frame's length in seconds.
    var frameSeconds: Double { 1 / Double(max(framesPerSecond, 1)) }
}
