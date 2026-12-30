//
//  KeywordRoom.swift
//  Atlas
//

import Foundation

/// How much of a language's keywords field is used, counted as App Store
/// Connect counts it.
struct KeywordRoom: Hashable, Sendable {
    var locale: StoreLocale
    var used: Int

    var free: Int { max(0, KeywordAnalysis.limit.maximum - used) }
}
