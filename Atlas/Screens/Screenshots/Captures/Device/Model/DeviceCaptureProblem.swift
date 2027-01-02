//
//  DeviceCaptureProblem.swift
//  Atlas
//

import Foundation

/// Why a capture can't become a screenshot of an app's own device (board
/// 117). Atlas never stretches, crops or pads an image to fit.
enum DeviceCaptureProblem: Hashable, Sendable {
    case unreadable
    case wrongSize(PixelSize)
    /// Apple Watch: the capture is the screenshot, and App Store Connect
    /// refuses transparency.
    case transparent(PixelSize)
    /// The set already has its 10.
    case noRoom(PixelSize)

    /// Nil when `file` can be used on `device`.
    init?(_ file: ScreenshotHandChosenFile, on device: DeviceSpec.Device) {
        let spec = device.spec
        guard let size = file.pixelSize else {
            self = .unreadable
            return
        }
        if !spec.accepts(size) {
            self = .wrongSize(size)
        } else if spec.pieces.captures == .finished, file.hasTransparency {
            self = .transparent(size)
        } else {
            return nil
        }
    }

    var isWrongSize: Bool {
        if case .wrongSize = self { return true }
        return false
    }

    /// "1920 × 1080 px", or that it isn't an image.
    var fact: String {
        switch self {
        case .unreadable:
            String(localized: "Not a PNG or JPEG image", comment: "kind:error · Import Captures, a file Atlas can’t read")
        case let .wrongSize(size), let .transparent(size), let .noRoom(size):
            DeviceSpec.pixelsTitle(size)
        }
    }

    /// What's wrong and what to do: "Half the size Apple needs. Capture it
    /// again.", "This is an iPad size."; nil when the size says it all.
    func advice(on device: DeviceSpec.Device) -> String? {
        switch self {
        case .unreadable:
            return nil
        case let .wrongSize(size):
            if Self.isHalf(size, of: device.spec) {
                return device.spec.pieces.captures == .finished
                    ? String(
                        localized: "Half the size Apple needs. Capture it again at full size.",
                        comment: "kind:error · Import Captures, an Apple Watch capture"
                    )
                    : String(localized: "Half the size Apple needs. Capture it again.", comment: "kind:error · Import Captures")
            }
            return DeviceSpec.all.first { $0.id != device && $0.accepts(size) }.map { Self.sizeTitle(of: $0.id) }
        case .transparent:
            return String(localized: "It has transparency. Save it without an alpha channel.", comment: "kind:error · Import Captures, an Apple Watch capture")
        case .noRoom:
            return String(localized: "The set takes 10 screenshots at most.", comment: "kind:error · Import Captures")
        }
    }

    private static func isHalf(_ size: PixelSize, of spec: DeviceSpec) -> Bool {
        spec.acceptedSizes.contains { $0 == PixelSize(width: size.width * 2, height: size.height * 2) }
    }

    /// "This is an iPad size."
    private static func sizeTitle(of device: DeviceSpec.Device) -> String {
        switch device {
        case .iPhone: String(localized: "This is an iPhone size.", comment: "kind:error · Import Captures")
        case .iPhoneDuoOuter, .iPhoneDuoInner: String(localized: "This is an iPhone Duo size.", comment: "kind:error · Import Captures")
        case .iPad: String(localized: "This is an iPad size.", comment: "kind:error · Import Captures")
        case .mac: String(localized: "This is a Mac size.", comment: "kind:error · Import Captures")
        case .visionPro: String(localized: "This is an Apple Vision Pro size.", comment: "kind:error · Import Captures")
        case .watch: String(localized: "This is an Apple Watch size.", comment: "kind:error · Import Captures")
        case .appleTV: String(localized: "This is an Apple TV size.", comment: "kind:error · Import Captures")
        }
    }
}
