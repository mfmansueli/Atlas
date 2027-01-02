//
//  ScreenshotPushRun+SizeSwap.swift
//  Atlas
//

import Foundation

// An Apple Watch size change that all went (README-DS §33).
extension ScreenshotPushRun {
    /// "Sent. The new size is in every language, and the old set is off.";
    /// nil for a push without one.
    var sizeSwapSentence: String? {
        guard let swap = plans.lazy.compactMap(\.sizeSwap).first else { return nil }
        let sent = Set(items.filter { $0.status == .done }.map(\.plan.id))
        guard swap.items.allSatisfy({ sent.contains($0.id) }) else { return nil }
        return swap.isRestore
            ? String(
                localized: "Sent. The previous screenshots are back in every language.",
                comment: "kind:description · a screenshot push that restored the Apple Watch size"
            )
            : String(
                localized: "Sent. The new size is in every language, and the old set is off.",
                comment: "kind:description · a screenshot push that changed the Apple Watch size"
            )
    }
}
