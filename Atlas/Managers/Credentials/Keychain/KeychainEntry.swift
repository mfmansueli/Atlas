//
//  KeychainEntry.swift
//  Atlas
//

import Foundation

/// One item of a Keychain service, without its data.
struct KeychainEntry: Hashable, Sendable {
    let account: String
    /// When it was first saved, also after it moved.
    let created: Date
}
