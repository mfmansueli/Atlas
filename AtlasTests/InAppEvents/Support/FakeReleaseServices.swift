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

    /// What every write throws instead, when set: a refusal at a step.
    var failure: SubmissionFailure?

    private func check() throws {
        if let failure { throw failure }
        if refuses { throw AppStoreConnectError.forbidden(detail: nil) }
    }
}
