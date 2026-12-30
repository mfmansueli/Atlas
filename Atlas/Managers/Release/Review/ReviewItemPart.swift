//
//  ReviewItemPart.swift
//  Atlas
//

import Foundation

/// One resource that goes into a review submission: a kind and the ID App
/// Store Connect gives it (a subscription's version, an event…). A new
/// subscription has two: its group's version and its own.
struct ReviewItemPart: Hashable, Codable, Sendable {
    var kind: ReviewItemKind
    var resourceID: String
}
