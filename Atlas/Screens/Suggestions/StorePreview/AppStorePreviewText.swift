//
//  AppStorePreviewText.swift
//  Atlas
//

import Foundation

/// A piece of text on the preview, and what the preview highlights in it: a
/// suggestion nobody has accepted yet, or the person's own change to the
/// page people see now.
struct AppStorePreviewText: Equatable, Sendable {
    var value = ""
    var isSuggested = false
    var isChanged = false
}
