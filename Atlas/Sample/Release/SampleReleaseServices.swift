//
//  SampleReleaseServices.swift
//  Atlas
//

import Foundation

/// Submitting and releasing without App Store Connect: Lumen 1.4 in the
/// scene's phase, moving on as the card's buttons are pressed. The other
/// sample apps are on the App Store.
@MainActor
struct SampleReleaseServices: ReleaseServices {
    var state = SampleReleaseState()
    var error: AppStoreConnectError?
    /// Apple refuses every write, e.g. for a key that may not submit.
    var refusesWrites = false
    /// How long every status read takes after the first, so the Submit
    /// sheet's own read of the builds stays in progress (submit-loading).
    var laterStatusDelay: Duration?
    /// The first read answers; the ones after it fail like this.
    var laterError: AppStoreConnectError?
    /// Apple takes forever: the page stays grey.
    var neverAnswers = false
    /// The version without a build.
    var hasNoBuild = false

    private let statusReads = SampleReleaseStatusReads()

    func status(for app: StoreApp, platform _: String?) async throws -> ReleaseStatus? {
        let read = statusReads.next()
        if let laterStatusDelay, read > 1 { try await Task.sleep(for: laterStatusDelay) }
        if let laterError, read > 1 { throw laterError }
        if let error { throw error }
        if neverAnswers { try await Task.sleep(for: .seconds(3600)) }
        guard app.id == SampleApps.AppID.lumen else { return SampleReleaseData.released(app) }
        var status = SampleReleaseData.status(state.phase)
        if hasNoBuild {
            status.builds = []
            status.attachedBuildID = nil
        }
        status.version.timing = state.timing
        if let review = state.versionReview { status.submission = review }
        return status
    }

    func review(for app: StoreApp, platform: String?) async throws -> ReviewSnapshot {
        if let error { throw error }
        if neverAnswers { try await Task.sleep(for: .seconds(3600)) }
        guard app.id == SampleApps.AppID.lumen else {
            return ReviewSnapshot(platform: platform, liveVersion: SampleReleaseData.released(app).version.versionString)
        }
        if var review = state.review {
            // What was approved has nothing new to send.
            review.pages.removeAll { state.approved.contains($0.versionID) }
            review.purchases.removeAll { $0.versionIDs.last.map(state.approved.contains) == true }
            return review
        }
        let own = SampleReleaseData.status(state.phase).submission
        return ReviewSnapshot(
            platform: platform, submissions: [own].compactMap(\.self), liveVersion: state.phase == .first ? nil : SampleReviewSnapshots.liveVersion
        )
    }

    func submit(_ plan: SubmissionPlan) async throws {
        try check()
        state.note(plan)
    }

    func takeOut(_ itemID: ReviewSubmissionItem.ID) async throws {
        try check()
        state.takeOut(itemID)
    }

    func cancelSubmission(_ id: VersionSubmission.ID) async throws {
        try check()
        state.cancel(id)
    }

    func resubmit(_ id: VersionSubmission.ID, fixed _: [ReviewSubmissionItem.ID]) async throws {
        try check()
        state.sendAgain(id)
    }

    func release(versionID _: String) async throws {
        try check()
        state.move(to: state.releasedPhase)
    }

    func setPhasedRelease(_: PhasedRelease.ID, to phased: PhasedRelease.State) async throws {
        try check()
        switch phased {
        case .paused: state.move(to: .paused)
        case .active: state.move(to: .phased)
        case .complete: state.move(to: .live)
        case .inactive: break
        }
    }

    private func check() throws {
        if refusesWrites { throw AppStoreConnectError.forbidden(detail: nil) }
    }
}
