//
//  ScreenshotHandSizes.swift
//  Atlas
//

import Foundation

/// The sizes App Store Connect takes for each device's screenshots,
/// upright; turned 90° they're taken too where the device turns. The same
/// rule Autopilot's captures follow: nothing is ever scaled to fit. The
/// sizes come from `DeviceSpec`'s one table.
enum ScreenshotHandSizes {
    static func accepted(on display: ScreenshotDisplayType) -> [PixelSize] {
        DeviceSpec.acceptedSizes(for: display)
    }

    static func accepts(_ size: PixelSize, on display: ScreenshotDisplayType) -> Bool {
        DeviceSpec.specs(for: display).contains { $0.accepts(size) }
    }

    /// "1320 × 2868", the size the device's set is made at.
    static func main(on display: ScreenshotDisplayType) -> String {
        accepted(on: display).first?.title ?? display.portraitPixelSize.title
    }

    /// "1290 × 2796 or 1260 × 2736": the other sizes it takes; nil when
    /// there's only one.
    static func others(on display: ScreenshotDisplayType) -> String? {
        let rest = accepted(on: display).dropFirst().map(\.title)
        guard let last = rest.last else { return nil }
        guard rest.count > 1 else { return last }
        return String(localized: "\(rest.dropLast().joined(separator: ", ")) or \(last)")
    }

    /// "1320 × 2868, 1290 × 2796 or 1260 × 2736".
    static func all(on display: ScreenshotDisplayType) -> String {
        let all = accepted(on: display).map(\.title)
        guard let last = all.last, all.count > 1 else { return all.first ?? "" }
        return String(localized: "\(all.dropLast().joined(separator: ", ")) or \(last)")
    }
}
