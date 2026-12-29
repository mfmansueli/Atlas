//
//  RejectionFix.swift
//  Atlas
//

import Foundation

/// One thing to fix before a rejected version goes back to Apple.
struct RejectionFix: Identifiable, Codable, Hashable, Sendable {
    var id: String
    /// "A demo account that works".
    var title: String
    /// "You type the password".
    var line: String
    var place: RejectionFixPlace
}
