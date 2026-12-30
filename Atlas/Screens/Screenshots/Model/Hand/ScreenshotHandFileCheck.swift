//
//  ScreenshotHandFileCheck.swift
//  Atlas
//

import Foundation

/// Whether a file can go into a device's set the way App Store Connect
/// takes it: a PNG or JPEG without transparency, in one of the device's
/// sizes, upright or turned, and on Apple Watch the size the other
/// languages use. Atlas never scales a screenshot to fit: App Review
/// rejects stretched ones.
enum ScreenshotHandFileCheck: Hashable, Sendable {
    case fits
    case unreadable
    case wrongSize(PixelSize)
    case transparent
    /// Apple Watch: a size the device takes, but not the one every
    /// language uses (`WatchSizeRule`).
    case otherWatchSize(PixelSize, uses: PixelSize, inOtherLanguages: Bool)

    /// Against every size `display`'s set takes (both of iPhone Duo's
    /// displays), for a folder of several languages and devices.
    init(_ file: ScreenshotHandChosenFile, on display: ScreenshotDisplayType) {
        guard let size = file.pixelSize else {
            self = .unreadable
            return
        }
        if !ScreenshotHandSizes.accepts(size, on: display) {
            self = .wrongSize(size)
        } else if file.hasTransparency {
            self = .transparent
        } else {
            self = .fits
        }
    }

    /// Against the device in the menu: its own sizes (one display of
    /// iPhone Duo), and on Apple Watch the size in use.
    init(_ file: ScreenshotHandChosenFile, device: DeviceSpec.Device, watch inUse: WatchSizeRule.InUse = .none) {
        let spec = device.spec
        guard let size = file.pixelSize else {
            self = .unreadable
            return
        }
        if !spec.accepts(size) {
            self = .wrongSize(size)
        } else if file.hasTransparency {
            self = .transparent
        } else if spec.sameSizeInEveryLanguage, case let .mismatch(uses, inOthers) = WatchSizeRule.check(size, inUse: inUse) {
            self = .otherWatchSize(size, uses: uses, inOtherLanguages: inOthers)
        } else {
            self = .fits
        }
    }

    var fits: Bool { self == .fits }

    /// "Wrong size · skipped", for a list of files.
    var shortTitle: String {
        switch self {
        case .fits: String(localized: "Ready", comment: "kind:status · a file that fits")
        case .unreadable: String(localized: "Not an image · skipped", comment: "kind:status")
        case .wrongSize: String(localized: "Wrong size · skipped", comment: "kind:status")
        case .transparent: String(localized: "Transparent · skipped", comment: "kind:status")
        case .otherWatchSize: String(localized: "Other size · skipped", comment: "kind:status · an Apple Watch file of another size")
        }
    }

    /// What's wrong and how to fix it; nil when it fits.
    func problem(fileName: String, on display: ScreenshotDisplayType) -> String? {
        switch self {
        case let .wrongSize(size):
            // Pixels are never grouped ("1179", not "1.179").
            String(
                localized: "\(size.title) isn’t an \(display.title) size. Use \(ScreenshotHandSizes.all(on: display)), upright or turned.",
                comment: "kind:error · a screenshot of a wrong size"
            )
        default:
            problem(fileName: fileName, device: DeviceSpec.Device(displayType: display))
        }
    }

    /// The same, saying the sizes of the device in the menu.
    func problem(fileName: String, device: DeviceSpec.Device) -> String? {
        switch self {
        case .fits:
            nil
        case .unreadable:
            String(localized: "“\(fileName)” isn’t a PNG or JPEG image Atlas can read.", comment: "kind:error")
        case let .wrongSize(size):
            device.spec.wrongSizeProblem(size)
        case .transparent:
            Self.transparencyProblem(fileName)
        case let .otherWatchSize(_, uses, inOthers):
            WatchSizeRule.problem(uses: uses, inOtherLanguages: inOthers)
        }
    }

    /// The same words for a product page's file.
    static func transparencyProblem(_ fileName: String) -> String {
        String(
            localized: "“\(fileName)” has transparency, which App Store Connect refuses. Save it without an alpha channel.",
            comment: "kind:error"
        )
    }
}
