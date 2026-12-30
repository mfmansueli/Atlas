//
//  ReviewRefusal.swift
//  Atlas
//

import Foundation

/// An item App Store Connect refused when Atlas sent it: said on its row
/// until the item changes or the person checks it again.
struct ReviewRefusal: Hashable, Sendable {
    /// `ReviewItem.revision` when it was refused.
    var revision: String

    var text: String {
        String(
            localized: "App Store Connect didn’t take it. Its words are below.",
            comment: "kind:error · Submit sheet, an item’s row; Apple’s own words are under Details"
        )
    }
}
