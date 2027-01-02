//
//  AppleWaitTestApple.swift
//  AtlasTests
//

import Foundation
@testable import Atlas

/// Apple as a wait's tests need it: refuses every read, or takes them, and
/// remembers the order they came in.
@MainActor
final class AppleWaitTestApple {
    /// What's left of the hour when it refuses; nil when it doesn't say.
    nonisolated let reported: Int?
    nonisolated let hour: AppleWait
    var refuses = true
    /// What an answer is when it isn't a refusal.
    var error: AppStoreConnectError?
    private(set) var asked: [String] = []

    /// Refuses until `seconds` after the start.
    init(until seconds: TimeInterval = 480, isEstimate: Bool = false, reported: Int? = nil) {
        self.reported = reported
        hour = AppleWait(from: AppleWaitTestClock.start, until: AppleWaitTestClock.start + seconds, isEstimate: isEstimate)
    }

    nonisolated var refusal: AppleRefusal { AppleRefusal(reported: reported, hour: hour) }

    func answer(to name: String) throws -> String {
        asked.append(name)
        if refuses { throw AppStoreConnectError.rateLimited }
        if let error { throw error }
        return name
    }

    /// `section` reads `name` through `center`.
    func read(_ name: String, as section: AppWorkspaceSection, keyID: String = "KEY", through center: AppleWaitCenter) -> Task<String, any Error> {
        Task {
            try await center.answer(as: section, keyID: keyID, refusal: { self.refusal }, ask: { try self.answer(to: name) })
        }
    }
}
