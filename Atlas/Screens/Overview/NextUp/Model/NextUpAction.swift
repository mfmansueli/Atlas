//
//  NextUpAction.swift
//  Atlas
//

import Foundation

/// An item's one button (README-DS §4, board 97): its title, how it looks
/// when it isn't the list's first item (which alone is Primary), and what
/// it does.
struct NextUpAction: Hashable, Sendable {
    /// How the button looks below the first item.
    enum Style: Hashable, Sendable {
        /// A repeated action, tinted: "Accept All 14", "Review…".
        case tinted
        /// A plain secondary: "Review", "Edit…".
        case secondary
        /// Starts an assistant from the page: sparkles and a purple label.
        case assistant
    }

    var title: String
    var style: Style
    var effect: NextUpEffect
}
