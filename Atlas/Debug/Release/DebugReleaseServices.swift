//
//  DebugReleaseServices.swift
//  Atlas
//

#if DEBUG
import Foundation

/// Submitting and releasing without App Store Connect: Lumen 1.4 in the
/// scene's phase, moving on as the card's buttons are pressed. The other
/// sample apps are on the App Store.
@MainActor
struct DebugReleaseServices: ReleaseServices {
    var state = DebugReleaseState()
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

    private let statusReads = DebugReleaseStatusReads()

    func status(for app: StoreApp, platform _: String?) async throws -> ReleaseStatus? {
        let read = statusReads.next()
        if let laterStatusDelay, read > 1 { try await Task.sleep(for: laterStatusDelay) }
        if let laterError, read > 1 { throw laterError }
        if let error { throw error }
        if neverAnswers { try await Task.sleep(for: .seconds(3600)) }
        guard app.id == DebugFixtures.AppID.lumen else { return DebugReleaseData.released(app) }
        var status = DebugReleaseData.status(state.phase)
        if hasNoBuild {
            status.builds = []
            status.attachedBuildID = nil
        }
        if let review = state.versionReview { status.submission = review }
        return status
    }

    func review(for app: StoreApp, platform: String?) async throws -> ReviewSnapshot {
        if let error { throw error }
        if neverAnswers { try await Task.sleep(for: .seconds(3600)) }
        guard app.id == DebugFixtures.AppID.lumen else {
            return ReviewSnapshot(platform: platform, liveVersion: DebugReleaseData.released(app).version.versionString)
        }
        if let review = state.review { return review }
        let own = DebugReleaseData.status(state.phase).submission
        return ReviewSnapshot(
            platform: platform, submissions: [own].compactMap(\.self), liveVersion: state.phase == .first ? nil : DebugReviewSnapshots.liveVersion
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
        state.phase = .phased
    }

    func setPhasedRelease(_: PhasedRelease.ID, to phased: PhasedRelease.State) async throws {
        try check()
        switch phased {
        case .paused: state.phase = .paused
        case .active: state.phase = .phased
        case .complete: state.phase = .live
        case .inactive: break
        }
    }

    private func check() throws {
        if refusesWrites { throw AppStoreConnectError.forbidden(detail: nil) }
    }
}
#endif
