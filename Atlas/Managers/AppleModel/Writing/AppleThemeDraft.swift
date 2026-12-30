//
//  AppleThemeDraft.swift
//  Atlas
//

import Foundation

/// A subject Apple's model found in the reviews it read. Atlas counts and
/// checks the reviews itself: the model only names the subject and points
/// at them.
struct AppleThemeDraft: Equatable, Sendable {
    var title: String
    var note: String
    /// Places in the list of reviews it was given, from 0.
    var reviewIndices: [Int]
}
