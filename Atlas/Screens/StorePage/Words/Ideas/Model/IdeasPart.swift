//
//  IdeasPart.swift
//  Atlas
//

import Foundation

/// The lists of Ideas from Apple, each asked for on its own, in this order.
enum IdeasPart: CaseIterable, Hashable, Sendable {
    /// The words for the app, in the country.
    case words
    /// Apple's popularity score for those words and the person's.
    case scores
    /// What people search most in a category.
    case category
    /// The phrases for the app, and their scores.
    case phrases
}
