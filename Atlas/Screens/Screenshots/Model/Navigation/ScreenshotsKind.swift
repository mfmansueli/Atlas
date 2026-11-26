//
//  ScreenshotsKind.swift
//  Atlas
//

import Foundation

/// What the Screenshots page shows under the language strip (board 93A,
/// README-DS §17): each device's screenshots, or the language's header and
/// search results artwork (board 94).
enum ScreenshotsKind: String, CaseIterable, Identifiable, Hashable, Sendable {
    case screenshots
    case headerAndSearch

    var id: String { rawValue }

    /// "Screenshots", "Header and Search": the segmented control's labels.
    var title: String {
        switch self {
        case .screenshots: String(localized: "Screenshots", comment: "kind:segment · Screenshots page")
        case .headerAndSearch: String(localized: "Header and Search", comment: "kind:segment · Screenshots page")
        }
    }
}
