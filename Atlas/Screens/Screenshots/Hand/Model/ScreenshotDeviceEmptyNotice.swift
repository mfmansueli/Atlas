//
//  ScreenshotDeviceEmptyNotice.swift
//  Atlas
//

import Foundation

/// The banner of a device without screenshots in the language or the
/// primary one (board 94): amber when App Review needs them ("Apple Vision
/// Pro needs at least one screenshot."), neutral when they're optional
/// ("No iPhone Duo screenshots yet.").
struct ScreenshotDeviceEmptyNotice: Hashable, Sendable {
    let device: DeviceSpec.Device
    let isRequired: Bool
    let title: String
    let message: String?

    var kind: BannerKind { isRequired ? .warning : .info }

    init(device: DeviceSpec.Device, appName: String) {
        let spec = device.spec
        self.device = device
        isRequired = spec.isRequired
        switch device {
        case .visionPro:
            title = String(localized: "Apple Vision Pro needs at least one screenshot.", comment: "kind:banner · title")
            message = String(
                localized: """
                \(appName)’s visionOS app can’t be sent for review without them. \
                Add \(spec.mainSize.title) images, or let Autopilot capture them from the app.
                """,
                comment: "kind:banner · message"
            )
        case .iPhoneDuoOuter, .iPhoneDuoInner:
            title = String(localized: "No iPhone Duo screenshots yet.", comment: "kind:banner · title")
            message = String(
                localized: """
                Optional until April 2027. With them, \(appName)’s page shows a Made for iPhone Duo badge. \
                The outer and inner displays each have a set.
                """,
                comment: "kind:banner · message"
            )
        default:
            title = String(localized: "No \(spec.name) screenshots yet.", comment: "kind:banner · title")
            message = spec.isRequired ? String(localized: "Required for this device.", comment: "kind:banner · message") : nil
        }
    }
}
