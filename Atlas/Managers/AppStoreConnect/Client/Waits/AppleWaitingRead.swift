//
//  AppleWaitingRead.swift
//  Atlas
//

import Foundation

/// One read a section asked for and has no answer to yet
/// (`AppleWaitCenter`).
struct AppleWaitingRead: Hashable, Sendable {
    let section: AppWorkspaceSection
    let keyID: String
    /// Nil for a read made of several requests.
    var url: URL?
    let since: Date
}
