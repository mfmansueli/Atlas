//
//  SubmitGroup.swift
//  Atlas
//

import Foundation

/// A group of the Submit sheet's list; empty ones are never made.
struct SubmitGroup: Identifiable, Hashable, Sendable {
    var id: String
    /// Nil for the release row, which stands by itself.
    var title: String?
    var rows: [SubmitRow]
}
