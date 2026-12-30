//
//  ReleasePhase.swift
//  Atlas
//

import Foundation

/// Where a version is on its way to the App Store, as the Overview's
/// version card and the sidebar's footer follow it: the version's stage
/// (`StoreVersionStage`) with what only a release has, like the day of a
/// phased one.
enum ReleasePhase: Hashable, Sendable {
    /// Not submitted yet, or back from a canceled submission.
    case prepare
    case waitingForReview
    case inReview
    /// App Review sent it back.
    case rejected
    /// Accepted, not approved: Apple publishes nothing of a submission
    /// before it has accepted all of it.
    case accepted
    /// Approved; the person chose to release it themselves.
    case pendingDeveloperRelease
    /// Approved; Apple releases it (right away, or on the chosen date).
    case pendingAppleRelease
    /// On the App Store, reaching automatic updates over 7 days.
    case phased(day: Int, isPaused: Bool)
    /// On the App Store for everyone.
    case live

    /// The phase App Store Connect's version state and phased release say.
    init(state: String, phased: PhasedRelease?) {
        // A version that isn't the app's any more has nothing on its way.
        guard !state.isEmpty, let listed = ListingVersionState(listed: state) else {
            self = .prepare
            return
        }
        switch StoreVersionStage(state: listed) {
        case .writing: self = .prepare
        case .rejected: self = .rejected
        case .waitingForApple: self = .waitingForReview
        case .inReview: self = .inReview
        case .approvedWaitingForPerson: self = .pendingDeveloperRelease
        case .approvedWaitingForApple: self = listed == .accepted ? .accepted : .pendingAppleRelease
        case .notStarted:
            if let phased, phased.isRollingOut {
                self = .phased(day: max(phased.day, 1), isPaused: phased.state == .paused)
            } else {
                self = .live
            }
        }
    }

    /// A stable name, for what's kept on this Mac.
    var key: String {
        switch self {
        case .prepare: "prepare"
        case .waitingForReview: "waiting"
        case .inReview: "review"
        case .rejected: "rejected"
        case .accepted: "accepted"
        case .pendingDeveloperRelease: "pending"
        case .pendingAppleRelease: "approved"
        case .phased: "phased"
        case .live: "live"
        }
    }

    /// Submitted and not yet out for everyone: worth checking on.
    var isInFlight: Bool {
        switch self {
        case .waitingForReview, .inReview, .accepted, .pendingDeveloperRelease, .pendingAppleRelease, .phased: true
        case .prepare, .rejected, .live: false
        }
    }

    /// Its name on a pill: App Store Connect's own, and "On the App Store"
    /// once people have it.
    var pillTitle: String {
        switch self {
        case .prepare: String(localized: "Prepare for Submission")
        case .waitingForReview: String(localized: "Waiting for Review")
        case .inReview: String(localized: "In Review")
        case .rejected: String(localized: "Rejected")
        case .accepted: ListingVersionState.accepted.title
        case .pendingDeveloperRelease: String(localized: "Pending Developer Release")
        case .pendingAppleRelease: String(localized: "Pending Apple Release")
        case let .phased(day, isPaused): Self.phasedTitle(day: day, isPaused: isPaused)
        case .live: ListingVersionState.readyForDistribution.title
        }
    }

    private static func phasedTitle(day: Int, isPaused: Bool) -> String {
        if isPaused { return String(localized: "Phased Release paused") }
        return String(localized: "Phased Release · Day \(day) of \(PhasedRelease.dayCount)")
    }
}
