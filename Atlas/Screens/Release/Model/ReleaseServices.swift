//
//  ReleaseServices.swift
//  Atlas
//

import Foundation

/// What submitting and releasing need from App Store Connect.
/// `LiveReleaseServices` talks to it; tests and DEBUG scenes use fakes.
/// Reading is one call; every other call is a write the person asked for
/// with a button.
@MainActor
protocol ReleaseServices {
    /// The version being prepared or on its way (of `platform` when
    /// given, e.g. `IOS`), else the one on the App Store; nil when the app
    /// has no version at all.
    func status(for app: StoreApp, platform: String?) async throws -> ReleaseStatus?
    /// The submissions that aren't finished on `platform`, and everything
    /// that could go to App Review next.
    func review(for app: StoreApp, platform: String?) async throws -> ReviewSnapshot
    /// The same, telling each part as it's read (`ReviewReadingStep`).
    func review(for app: StoreApp, platform: String?, arrived: @escaping @Sendable (ReviewReadingStep) -> Void) async throws -> ReviewSnapshot
    /// Sends one submission: the version and what goes with it, or what
    /// goes without one. Throws a `SubmissionFailure`.
    func submit(_ plan: SubmissionPlan) async throws
    /// Takes a rejected item out of its submission; the others go ahead.
    func takeOut(_ itemID: ReviewSubmissionItem.ID) async throws
    /// Takes a submission back while it waits for review or is in review:
    /// everything in it comes back.
    func cancelSubmission(_ id: VersionSubmission.ID) async throws
    /// Sends a submission App Review returned back to it, with the
    /// rejected items that are fixed.
    func resubmit(_ id: VersionSubmission.ID, fixed itemIDs: [ReviewSubmissionItem.ID]) async throws
    /// Releases an approved version that waits for the person.
    func release(versionID: String) async throws
    /// Pauses, resumes or completes a phased release.
    func setPhasedRelease(_ id: PhasedRelease.ID, to state: PhasedRelease.State) async throws
    /// The builds uploaded for one version and the one attached to it
    /// (`get_app_versions`).
    func builds(for app: StoreApp, versionID: String, versionString: String, platform: String?) async throws -> ReleaseVersionBuilds
    /// The tries to send a build for one version, newest first, also the
    /// ones Apple refused (`get_app_versions`). Nil when they can't be
    /// read: the builds are shown without them.
    func uploads(for app: StoreApp, versionString: String, platform: String?) async -> [BuildUpload]?
}

extension ReleaseServices {
    /// Nothing, where it can't be read (fakes).
    func review(for _: StoreApp, platform: String?) async throws -> ReviewSnapshot {
        ReviewSnapshot(platform: platform)
    }

    /// Every part at the end, where they aren't read apart (fakes).
    func review(
        for app: StoreApp, platform: String?, arrived: @escaping @Sendable (ReviewReadingStep) -> Void
    ) async throws -> ReviewSnapshot {
        let snapshot = try await review(for: app, platform: platform)
        ReviewReadingStep.allCases.forEach(arrived)
        return snapshot
    }

    /// None, where builds can't be read (DEBUG scenes, fakes).
    func builds(for _: StoreApp, versionID _: String, versionString _: String, platform _: String?) async throws -> ReleaseVersionBuilds {
        ReleaseVersionBuilds()
    }

    /// Not read, where uploads can't be (fakes).
    func uploads(for _: StoreApp, versionString _: String, platform _: String?) async -> [BuildUpload]? { nil }
}
