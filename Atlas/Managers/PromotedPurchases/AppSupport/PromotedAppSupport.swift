//
//  PromotedAppSupport.swift
//  Atlas
//

import Foundation

/// What Atlas knows about an app and promoted purchases, kept on this Mac:
/// what it found in the project and what the person said.
struct PromotedAppSupport: Codable, Hashable, Sendable {
    enum Answer: String, Codable, Hashable, Sendable {
        case canFinish
        case notYet
    }

    /// The code that takes a purchase from the App Store.
    struct Evidence: Codable, Hashable, Sendable {
        /// "PurchaseIntent".
        var what: String
        /// Under the project folder.
        var file: String
        var line: Int
    }

    /// One look through the project.
    struct Scan: Codable, Hashable, Sendable {
        /// Nil: the code isn't there.
        var evidence: Evidence?
        var readAt: Date
    }

    var scan: Scan?
    var answer: Answer?
    /// The version on the App Store when the code was missing: until
    /// another one is there, people have an app without it. Empty when the
    /// app had none.
    private(set) var missingVersion: String?

    /// The person knows best: a library can do it without a line Atlas
    /// recognizes.
    func state(liveVersion: String?) -> PromotedAppSupportState {
        if answer == .canFinish { return .supported }
        guard let scan else { return answer == .notYet ? .missing : .unknown }
        guard scan.evidence != nil else { return .missing }
        return missingVersion == nil || missingVersion != (liveVersion ?? "") ? .supported : .waitingForBuild
    }

    mutating func note(_ scan: Scan, liveVersion: String?) {
        self.scan = scan
        if scan.evidence == nil, answer != .canFinish { missingVersion = liveVersion ?? "" }
    }

    mutating func note(_ answer: Answer, liveVersion: String?) {
        self.answer = answer
        missingVersion = answer == .canFinish ? nil : liveVersion ?? ""
    }
}
