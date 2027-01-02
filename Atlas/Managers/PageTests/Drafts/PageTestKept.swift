//
//  PageTestKept.swift
//  Atlas
//

import Foundation

/// What Atlas keeps on this Mac of an app's page test.
struct PageTestKept: Codable, Hashable, Sendable {
    /// The test saved for later.
    var draft: PageTestDraft?
    /// The finished test the person is done with, so the page is free for a
    /// new one.
    var closedTestID: String?

    var isEmpty: Bool { draft == nil && closedTestID == nil }
}
