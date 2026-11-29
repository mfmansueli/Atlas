//
//  TwoPathFact.swift
//  Atlas
//

import Foundation

/// One line of a details layer: "Straight from search · 9 downloads tapped
/// Get in the results…". Used by "How these two numbers are made" and by
/// "Is this you?"'s Why?.
struct TwoPathFact: Hashable, Sendable, Identifiable {
    var label: String
    var value: String

    var id: String { label }
}
