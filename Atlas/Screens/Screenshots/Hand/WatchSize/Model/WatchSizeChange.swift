//
//  WatchSizeChange.swift
//  Atlas
//

import Foundation

/// Apple Watch screenshots of a new size waiting to be pushed: the page says
/// so, and that the old set comes off with the push (README-DS §33).
struct WatchSizeChange: Hashable, Sendable {
    var newSize: PixelSize
    /// The size that leaves; the one most live screenshots have.
    var oldSize: PixelSize
    /// Languages whose screenshots still have another size than the new one.
    var languagesLeft: [StoreLocale]

    var title: String {
        String(localized: "New size: \(DeviceSpec.pixelsTitle(newSize))", comment: "kind:title · Apple Watch screenshots changed size")
    }

    var detail: String {
        let leaves = String(
            localized: "When you push, the old set at \(DeviceSpec.pixelsTitle(oldSize)) comes off the App Store page.",
            comment: "kind:note · Apple Watch screenshots changed size"
        )
        guard !languagesLeft.isEmpty else { return leaves }
        let left = languagesLeft.count > 3
            ? String(localized: "\(languagesLeft.count) languages still need the new size.", comment: "kind:note · Apple Watch screenshots changed size in some languages")
            : languagesLeft.count == 1
            ? String(localized: "\(languagesLeft[0].name) still needs the new size.", comment: "kind:note · Apple Watch screenshots changed size in some languages")
            : String(
                localized: "\(WatchSizeText.joined(languagesLeft.map(\.name))) still need the new size.",
                comment: "kind:note · Apple Watch screenshots changed size in some languages"
            )
        return "\(leaves) \(left)"
    }
}
