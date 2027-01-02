//
//  WordsSheet.swift
//  Atlas
//

import Foundation

/// The sheets Check Words opens.
enum WordsSheet: Identifiable, Hashable, Sendable {
    /// "Add a Word…".
    case tryWord
    /// "Change Country…".
    case country
    /// "Connect Apple Ads…".
    case connect
    /// "Make Room…", for the words that don't fit.
    case makeRoom([String])
    /// "Change Category…".
    case category

    var id: Self { self }
}
