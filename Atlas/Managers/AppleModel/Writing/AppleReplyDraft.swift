//
//  AppleReplyDraft.swift
//  Atlas
//

import Foundation

/// A reply Apple's model wrote for one review, before Atlas checks it.
struct AppleReplyDraft: Equatable, Sendable {
    var text: String
    /// What it says, in the app's language; empty when it's already in it.
    var meaning = ""
}
