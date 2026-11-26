//
//  ScreenshotDeviceThumbnail.swift
//  Atlas
//

import CoreGraphics

/// How large a device's screenshots show on the page (board 94): a width
/// per device, the height from the screenshot's own shape (or the device's
/// size Atlas asks for), so Vision Pro and Mac lie down and Watch and Duo
/// are wider than iPhone.
enum ScreenshotDeviceThumbnail {
    static func width(for device: DeviceSpec.Device) -> CGFloat {
        switch device {
        case .iPhone: Metrics.screenshotThumbWidthIPhone
        case .iPhoneDuoOuter: Metrics.screenshotThumbWidthIPhoneDuoOuter
        case .iPhoneDuoInner: Metrics.screenshotThumbWidthIPhoneDuoInner
        case .iPad: Metrics.screenshotThumbWidthIPad
        case .mac: Metrics.screenshotThumbWidthMac
        case .visionPro: Metrics.screenshotThumbWidthVisionPro
        case .watch: Metrics.screenshotThumbWidthWatch
        case .appleTV: Metrics.screenshotThumbWidthAppleTV
        }
    }

    /// The height of a screenshot of `size` at the device's width; a size
    /// the device doesn't take (or none) uses its main size's shape.
    static func height(for device: DeviceSpec.Device, size: PixelSize?) -> CGFloat {
        let spec = device.spec
        let shape = size.flatMap { spec.accepts($0) ? $0 : nil } ?? spec.mainSize
        return (width(for: device) * CGFloat(shape.height) / CGFloat(max(1, shape.width))).rounded()
    }
}
