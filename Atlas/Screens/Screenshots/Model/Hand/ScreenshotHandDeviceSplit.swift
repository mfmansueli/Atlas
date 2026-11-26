//
//  ScreenshotHandDeviceSplit.swift
//  Atlas
//

import Foundation

/// Which device of the menu a screenshot shows under. iPhone Duo's outer
/// and inner displays are two specs of one App Store Connect set
/// (`APP_IPHONE_DUO` takes both sizes), so its screenshots are shown,
/// counted and added per display by their pixel size. The set's 10 places
/// stay shared between the two displays (to check with Apple).
enum ScreenshotHandDeviceSplit {
    /// The device a screenshot of `size` belongs to in `display`'s set:
    /// on iPhone Duo the display its size is for (the inner one, which
    /// templates render, when the size is unknown or neither); the
    /// display's one device elsewhere.
    static func device(for size: PixelSize?, on display: ScreenshotDisplayType) -> DeviceSpec.Device {
        let fallback = DeviceSpec.Device(displayType: display)
        guard DeviceSpec.specs(for: display).count > 1, let size else { return fallback }
        return DeviceSpec.spec(for: size, on: display)?.id ?? fallback
    }

    /// The indices of `sizes` that show under `device`, in order.
    static func indices(of sizes: [PixelSize?], on device: DeviceSpec.Device) -> [Int] {
        sizes.indices.filter { self.device(for: sizes[$0], on: device.displayType) == device }
    }

    /// How many of `sizes` show under `device`.
    static func count(of sizes: [PixelSize?], on device: DeviceSpec.Device) -> Int {
        indices(of: sizes, on: device).count
    }
}
