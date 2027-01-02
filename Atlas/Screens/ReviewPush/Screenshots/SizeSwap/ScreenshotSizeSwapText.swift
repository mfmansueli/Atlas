//
//  ScreenshotSizeSwapText.swift
//  Atlas
//

import Foundation

/// The words of an Apple Watch size change in Review & Push (README-DS §33).
struct ScreenshotSizeSwapText {
    let swap: ScreenshotSizeSwap

    /// "Screenshots · Apple Watch · new size".
    var heading: String {
        swap.isRestore
            ? String(localized: "Screenshots · Apple Watch · previous size", comment: "kind:section-title · Review & Push, a restored Apple Watch size")
            : String(localized: "Screenshots · Apple Watch · new size", comment: "kind:section-title · Review & Push, a new Apple Watch size")
    }

    func adds(_ side: ScreenshotSizeSwap.Side) -> String {
        let size = DeviceSpec.pixelsTitle(side.size)
        return swap.isRestore
            ? String(localized: "Brings back \(side.count) at \(size)", comment: "kind:review-row · Review & Push, Apple Watch screenshots put back")
            : String(localized: "Adds \(side.count) at \(size)", comment: "kind:review-row · Review & Push, Apple Watch screenshots of a new size")
    }

    func addsPill() -> String {
        swap.isRestore
            ? String(localized: "Restored", comment: "kind:status · Review & Push, screenshots put back")
            : String(localized: "New", comment: "kind:status · Review & Push, screenshots of a new size")
    }

    func takesOff(_ side: ScreenshotSizeSwap.Side) -> String {
        String(
            localized: "Takes off \(side.count) at \(DeviceSpec.pixelsTitle(side.size))",
            comment: "kind:review-row · Review & Push, Apple Watch screenshots of the old size"
        )
    }

    /// "The set you have now, in the same 3 languages", or for a restore
    /// "Added by the push of December 28".
    func takesOffDetail(_ side: ScreenshotSizeSwap.Side) -> String {
        if let date = swap.restoredFrom {
            return String(localized: "Added by the push of \(WatchSizeText.day(date))", comment: "kind:description · Review & Push, what a restore takes off")
        }
        let languages = side.shares.map(\.locale)
        guard let adding = swap.adding else {
            return String(localized: "The old set. The new one is up already.", comment: "kind:description · Review & Push, only the old size is left")
        }
        if let only = languages.first, languages.count == 1 {
            return String(localized: "The set you have now, in \(only.name)", comment: "kind:description · Review & Push, the old size")
        }
        return Set(languages) == Set(adding.shares.map(\.locale))
            ? String(localized: "The set you have now, in the same \(languages.count) languages", comment: "kind:description · Review & Push, the old size")
            : String(localized: "The set you have now, in \(languages.count) languages", comment: "kind:description · Review & Push, the old size")
    }

    var orderTitle: String {
        swap.isRestore
            ? String(localized: "The previous set goes up first", comment: "kind:title · Review & Push, a restored Apple Watch size")
            : String(localized: "The new set goes up first", comment: "kind:title · Review & Push, a new Apple Watch size")
    }

    var orderDetail: String {
        swap.isRestore
            ? String(
                localized: "The set you have now comes off only when every screenshot has arrived.",
                comment: "kind:note · Review & Push, a restored Apple Watch size"
            )
            : String(
                localized: "The old one comes off only when every new screenshot has arrived. If one fails, the old set stays.",
                comment: "kind:note · Review & Push, a new Apple Watch size"
            )
    }

    // MARK: - VoiceOver

    /// "New: adds 15 screenshots at 422 by 514 pixels".
    func addsSpoken(_ side: ScreenshotSizeSwap.Side) -> String {
        let size = WatchSizeText.spoken(side.size)
        return swap.isRestore
            ? String(localized: "Restored: brings back \(side.count) screenshots at \(size)", comment: "kind:accessibility-label · Review & Push, a restored Apple Watch size")
            : String(localized: "New: adds \(side.count) screenshots at \(size)", comment: "kind:accessibility-label · Review & Push, a new Apple Watch size")
    }

    /// "Comes off: 15 screenshots at 396 by 484 pixels".
    static func comesOffSpoken(_ count: Int, at size: PixelSize) -> String {
        String(localized: "Comes off: \(count) screenshots at \(WatchSizeText.spoken(size))", comment: "kind:accessibility-label · Apple Watch screenshots of the old size")
    }
}
