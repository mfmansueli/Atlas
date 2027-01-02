//
//  ScreenshotDeviceThumbnail.swift
//  Atlas
//

import CoreGraphics

/// How a device's screenshots show on the page (boards 94 and 115): a width
/// per device, the height from the screenshot's own shape (or the device's
/// size Atlas asks for), so Vision Pro and Mac lie down and Watch and Duo
/// are wider than iPhone; the corner, and where the number and the state go.
enum ScreenshotDeviceThumbnail {
    /// What the tile looks like, by the shape of the device.
    enum Style: Hashable, Sendable {
        /// iPhone, iPhone Duo and iPad: the state centred under it.
        case phone
        /// Mac, Apple Vision Pro and Apple TV: lying down, the state under
        /// its left edge, and its edge in blue while it isn't pushed.
        case window
        /// Apple Watch: the same, on black with the watch's corner and the
        /// number at the bottom, clear of the clock.
        case watch
    }

    static func style(for device: DeviceSpec.Device) -> Style {
        switch device {
        case .iPhone, .iPhoneDuoOuter, .iPhoneDuoInner, .iPad: .phone
        case .mac, .visionPro, .appleTV: .window
        case .watch: .watch
        }
    }

    /// `isCompact`: the page is under 760 pt, where three that lie down
    /// still fit in a row.
    static func width(for device: DeviceSpec.Device, isCompact: Bool = false) -> CGFloat {
        if isCompact, style(for: device) == .window { return Metrics.screenshotThumbWidthCompact }
        return switch device {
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

    /// The empty slot's: as wide as a screenshot that lies down, a little
    /// wider than a watch.
    static func addTileWidth(for device: DeviceSpec.Device, isCompact: Bool = false) -> CGFloat {
        switch style(for: device) {
        case .phone: Metrics.screenshotAddTileWidth
        case .window: width(for: device, isCompact: isCompact)
        case .watch: Metrics.screenshotAddTileWidthWatch
        }
    }

    static func cornerRadius(for device: DeviceSpec.Device) -> CGFloat {
        switch style(for: device) {
        case .phone: max(Radius.menuRow, width(for: device) * 0.06)
        case .window: Metrics.screenshotThumbRadius
        case .watch: Metrics.screenshotThumbRadiusWatch
        }
    }

    /// The height of a screenshot of `size` at the device's width; a size
    /// the device doesn't take (or none) uses its main size's shape.
    static func height(for device: DeviceSpec.Device, size: PixelSize?, isCompact: Bool = false) -> CGFloat {
        let spec = device.spec
        let shape = size.flatMap { spec.accepts($0) ? $0 : nil } ?? spec.mainSize
        return (width(for: device, isCompact: isCompact) * CGFloat(shape.height) / CGFloat(max(1, shape.width))).rounded()
    }
}
