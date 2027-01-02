//
//  DeviceSpec.swift
//  Atlas
//

import Foundation

/// One device's screenshot rules as App Store Connect takes them (boards 93A
/// and 94, README-DS §17): the size Atlas asks for, the other sizes Apple
/// accepts and which smaller devices use them scaled, whether the set is
/// required and why, and the short note under the device row. iPhone Duo's
/// outer and inner displays are two specs of one App Store Connect set
/// (`APP_IPHONE_DUO`), each with its own screenshots in every language.
///
/// The values live in one table, `DeviceSpec.all` (`DeviceSpec+Table`).
/// Apple changes them with new devices: check App Store Connect Help →
/// Screenshot specifications before each release.
struct DeviceSpec: Identifiable, Hashable, Sendable {
    /// The devices of the device menu, in its order.
    enum Device: String, CaseIterable, Codable, Hashable, Sendable {
        case iPhone
        case iPhoneDuoOuter
        case iPhoneDuoInner
        case iPad
        case mac
        case visionPro
        case watch
        /// Not in the menu's table; listed so every display type has a spec.
        case appleTV

        /// The App Store Connect set its screenshots go in.
        var displayType: ScreenshotDisplayType {
            switch self {
            case .iPhone: .iPhone
            case .iPhoneDuoOuter, .iPhoneDuoInner: .iPhoneDuo
            case .iPad: .iPad
            case .mac: .mac
            case .visionPro: .visionPro
            case .watch: .watch
            case .appleTV: .appleTV
            }
        }

        /// The device for a display type: iPhone Duo keeps the display in
        /// view (`current`), else its inner display, the one templates
        /// render.
        init(displayType: ScreenshotDisplayType, keeping current: Device? = nil) {
            if let current, current.displayType == displayType {
                self = current
                return
            }
            self = switch displayType {
            case .iPhone: .iPhone
            case .iPhoneDuo: .iPhoneDuoInner
            case .iPad: .iPad
            case .mac: .mac
            case .visionPro: .visionPro
            case .watch: .watch
            case .appleTV: .appleTV
            }
        }

        var spec: DeviceSpec { DeviceSpec.spec(self) }
    }

    /// The device menu's three groups.
    enum Group: CaseIterable, Hashable, Sendable {
        case iPhone
        case iPadAndMac
        case other

        /// "iPhone", "iPad and Mac", "Other devices".
        var title: String {
            switch self {
            case .iPhone: String(localized: "iPhone", comment: "kind:section-title · device menu group")
            case .iPadAndMac: String(localized: "iPad and Mac", comment: "kind:section-title · device menu group")
            case .other: String(localized: "Other devices", comment: "kind:section-title · device menu group")
            }
        }
    }

    /// A row of the Sizes popover: "Also accepted · 1290 × 2796 · 1260 × 2736".
    struct SizeRow: Hashable, Sendable {
        /// "Use", "Also accepted", "Smaller iPhones"; empty continues the row above.
        let title: String
        let value: String
        /// The size Atlas asks for: drawn first and in the primary colour.
        var isMain = false
    }

    let id: Device
    let group: Group
    /// "iPhone 6.9″", "iPhone Duo · outer display".
    let name: String
    /// "iPhone", "iPhone Duo", for compact labels.
    let shortName: String
    /// The size Atlas asks for, as Apple lists it: 1320 × 2868; Mac 2880 × 1800.
    let mainSize: PixelSize
    /// The other sizes App Store Connect takes for this set.
    let alsoAccepted: [PixelSize]
    /// Turned 90° the sizes are taken too (iPhone, iPhone Duo, iPad).
    let takesTurned: Bool
    /// What the set has besides its screenshots: header and search artwork,
    /// App Previews, captions, and what becomes of its captures.
    let pieces: Pieces
    /// Whether App Review needs at least one screenshot here for an app that
    /// runs on the device.
    let isRequired: Bool
    /// Why it's required or optional, one sentence.
    let requirement: String
    /// The short note on the device row: "Smaller iPhones use these, scaled".
    let note: String
    /// The Sizes popover's table.
    let sizeRows: [SizeRow]
    /// Apple Watch: every language's screenshots must be one size.
    let sameSizeInEveryLanguage: Bool

    /// Screenshots a language's set takes, at most.
    static let capacity = 10
    /// At least one per language where the set is required.
    static let minimum = 1

    /// The main size first, then the others; turned ones aren't listed.
    var acceptedSizes: [PixelSize] { [mainSize] + alsoAccepted }

    /// Whether App Store Connect takes an image of `size` in this set.
    func accepts(_ size: PixelSize) -> Bool {
        acceptedSizes.contains { $0 == size || (takesTurned && $0.rotated == size) }
    }

    /// "1320 × 2868 px".
    var mainSizeTitle: String { Self.pixelsTitle(mainSize) }

    static func pixelsTitle(_ size: PixelSize) -> String {
        String(localized: "\(size.title) px", comment: "kind:label · a device's screenshot size in pixels")
    }

    var displayType: ScreenshotDisplayType { id.displayType }
}
