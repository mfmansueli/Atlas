//
//  RejectionReport.swift
//  Atlas
//

import Foundation

/// What the assistant made of App Review's message, after the person
/// pasted it: why the version was rejected and what to fix.
struct RejectionReport: Codable, Hashable, Sendable {
    static let fixLimit = 6

    var appID: StoreApp.ID
    var versionString: String
    var client: String
    var receivedAt: Date
    /// The reason in one sentence, e.g. "the demo account didn’t sign in."
    var summary: String
    var fixes: [RejectionFix]
}
