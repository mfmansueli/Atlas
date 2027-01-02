//
//  CaptureIssue.swift
//  Atlas
//

import Foundation

/// Why a file can't be matched on its own (design README §2 "Captures"),
/// worded as the matching row explains it.
enum CaptureIssue: Hashable, Sendable {
    /// "pt" could be Portuguese (Brazil) or Portuguese (Portugal).
    case ambiguousLocale(code: String, candidates: [StoreLocale])
    /// Not an App Store locale, or no locale in the path at all.
    case unknownLocale(code: String?)
    /// Taken on a smaller device than the set's: it would be scaled up.
    case smallerDevice(deviceName: String?, size: PixelSize, display: ScreenshotDisplayType)
    /// A slot past the template's last.
    case extraSlot(number: Int, slotCount: Int)
    /// A slot past the 10 a set can hold.
    case tooManySlots(number: Int)
    /// Not a screenshot of a device the app takes captures of: iPhone and
    /// iPad, or only Mac. An app only for Apple Watch or Apple Vision Pro
    /// takes none from files.
    case unknownDevice(size: PixelSize?, family: AppScreenshotFamily = .iOS)

    /// "“pt” isn’t an App Store locale.", "Taken on iPhone 16e (1170 ×
    /// 2532). The 6.9″ set needs 1320 × 2868.", "Slot 6, but the template
    /// has 5 slots."
    var message: String {
        switch self {
        case let .ambiguousLocale(code, _):
            String(localized: "“\(code)” isn’t an App Store locale.")
        case let .unknownLocale(code?):
            String(localized: "“\(code)” isn’t an App Store locale.")
        case .unknownLocale(nil):
            String(localized: "Nothing in the path names a locale.")
        case let .smallerDevice(deviceName, size, display):
            String(localized: "Taken on \(deviceName ?? display.shortTitle) (\(size.title)). The \(Self.setName(display)) set needs \(Self.neededSize(display, like: size).title).")
        case let .extraSlot(number, slotCount):
            String(localized: "Slot \(number), but the template has \(slotCount) slots.")
        case let .tooManySlots(number):
            String(localized: "Slot \(number), but a set holds at most \(ScreenshotTemplate.maximumSlots) screenshots.")
        case let .unknownDevice(size?, family):
            Self.wrongDevice(size, family: family)
        case .unknownDevice(nil, _):
            String(localized: "Not a PNG screenshot Atlas can read.")
        }
    }

    /// "1000 × 1000 isn’t an iPhone or iPad screenshot size.", "1320 × 2868
    /// isn’t a Mac screenshot size.", "Apple Watch screenshots can’t be used
    /// as captures."
    private static func wrongDevice(_ size: PixelSize, family: AppScreenshotFamily) -> String {
        switch family {
        case .iOS:
            String(localized: "\(size.title) isn’t an iPhone or iPad screenshot size.")
        case .mac:
            String(localized: "\(size.title) isn’t a Mac screenshot size.", comment: "kind:error · Captures, a file that doesn’t match")
        case .vision, .watch:
            String(
                localized: "\(family.mainDisplay.title) screenshots can’t be used as captures.",
                comment: "kind:error · Captures, from App Store Connect"
            )
        }
    }

    /// "6.9″", "13″", "iPhone Duo", "Mac".
    private static func setName(_ display: ScreenshotDisplayType) -> String {
        switch display {
        case .iPad: String(localized: "13″")
        case .iPhoneDuo: String(localized: "iPhone Duo")
        case .mac: display.title
        default: String(localized: "6.9″")
        }
    }

    /// The set's size in the capture's orientation.
    private static func neededSize(_ display: ScreenshotDisplayType, like size: PixelSize) -> PixelSize {
        size.isLandscape ? display.portraitPixelSize.rotated : display.portraitPixelSize
    }
}
