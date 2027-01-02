//
//  FakeReleaseServices.swift
//  AtlasTests
//

import Foundation
@testable import Atlas

/// Submitting without App Store Connect: what was asked is recorded.
@MainActor
final class FakeReleaseServices: ReleaseServices {
    var status: ReleaseStatus?
    /// What App Review has and what could go; nothing by default.
    var reviewSnapshot = ReviewSnapshot()
    /// The review can't be read.
    var failsReview = false
    var refuses = false
    private(set) var plans: [SubmissionPlan] = []
    private(set) var actions: [String] = []
    private(set) var reviewReads = 0
    /// The review's read tells these parts, then waits for its end.
    var reviewHold: (steps: [ReviewReadingStep], end: AsyncStream<Void>)?

    /// The next read of the version ends with this, and answers what was
    /// true when it began.
    var statusHold: AsyncStream<Void>?

    func status(for _: StoreApp, platform _: String?) async throws -> ReleaseStatus? {
        let read = status
        if let hold = statusHold {
            statusHold = nil
            for await _ in hold {}
        }
        return read
    }

    func review(
        for app: StoreApp, platform: String?, arrived: @escaping @Sendable (ReviewReadingStep) -> Void
    ) async throws -> ReviewSnapshot {
        if let hold = reviewHold {
            reviewHold = nil
            hold.steps.forEach(arrived)
            for await _ in hold.end {}
        }
        let snapshot = try await review(for: app, platform: platform)
        ReviewReadingStep.allCases.forEach(arrived)
        return snapshot
    }

    func review(for _: StoreApp, platform _: String?) async throws -> ReviewSnapshot {
        reviewReads += 1
        if failsReview { throw AppStoreConnectError.forbidden(detail: nil) }
        return reviewSnapshot
    }

    func submit(_ plan: SubmissionPlan) async throws {
        try check()
        plans.append(plan)
    }

    func cancelSubmission(_ id: VersionSubmission.ID) async throws {
        try check()
        actions.append("cancel \(id)")
    }

    func resubmit(_ id: VersionSubmission.ID, fixed itemIDs: [ReviewSubmissionItem.ID]) async throws {
        try check()
        actions.append("resubmit \(id) \(itemIDs.joined(separator: ","))")
    }

    func takeOut(_ itemID: ReviewSubmissionItem.ID) async throws {
        try check()
        actions.append("takeOut \(itemID)")
    }

    func release(versionID: String) async throws {
        try check()
        actions.append("release \(versionID)")
    }

    func setPhasedRelease(_ id: PhasedRelease.ID, to state: PhasedRelease.State) async throws {
        try check()
        actions.append("phased \(id) \(state.rawValue)")
    }

    /// Each version's builds, by version id.
    var versionBuilds: [String: ReleaseVersionBuilds] = [:]
    /// Versions whose builds can't be read.
    var failingBuilds: Set<String> = []

    func builds(for _: StoreApp, versionID: String, versionString _: String, platform _: String?) async throws -> ReleaseVersionBuilds {
        if failingBuilds.contains(versionID) { throw AppStoreConnectError.forbidden(detail: nil) }
        return versionBuilds[versionID] ?? ReleaseVersionBuilds()
    }

    /// Each version's uploads, by version number; nil can't be read.
    var versionUploads: [String: [BuildUpload]] = [:]
    /// The versions whose uploads were asked for.
    private(set) var uploadReads: [String] = []

    func uploads(for _: StoreApp, versionString: String, platform _: String?) async -> [BuildUpload]? {
        uploadReads.append(versionString)
        return versionUploads[versionString]
    }

    /// What every write throws instead, when set: a refusal at a step.
    var failure: SubmissionFailure?

    private func check() throws {
        if let failure { throw failure }
        if refuses { throw AppStoreConnectError.forbidden(detail: nil) }
    }
}
