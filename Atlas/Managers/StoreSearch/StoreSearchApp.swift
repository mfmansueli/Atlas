//
//  StoreSearchApp.swift
//  Atlas
//

import Foundation

/// An app Apple's public search shows for a word: its name and how many
/// ratings it has in that country. Nothing else of its page is kept.
struct StoreSearchApp: Hashable, Codable, Identifiable, Sendable {
    let id: Int
    let name: String
    let ratingCount: Int
}
