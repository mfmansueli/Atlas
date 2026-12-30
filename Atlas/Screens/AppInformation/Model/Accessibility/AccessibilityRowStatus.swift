//
//  AccessibilityRowStatus.swift
//  Atlas
//

import Foundation

/// A feature row in the editor, against the published declaration.
enum AccessibilityRowStatus: Hashable, Sendable {
    /// On the product page, and still checked.
    case live
    /// Checked, not published.
    case adds
    /// Published, now unchecked.
    case removes

    var title: String {
        switch self {
        case .live: String(localized: "On the App Store", comment: "kind:status · Accessibility, a feature people see on the product page")
        case .adds: String(localized: "Adds")
        case .removes: String(localized: "Removes")
        }
    }
}
