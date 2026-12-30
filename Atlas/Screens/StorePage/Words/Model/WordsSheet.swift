//
//  WordsSheet.swift
//  Atlas
//

import Foundation

/// The sheets Check Words opens.
enum WordsSheet: String, Identifiable, Hashable, Sendable {
    /// "Add a Word…".
    case tryWord
    /// "Change Country…".
    case country
    /// "Connect Apple Ads…".
    case connect

    var id: String { rawValue }
}
