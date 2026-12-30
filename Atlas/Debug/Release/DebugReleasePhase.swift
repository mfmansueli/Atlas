//
//  DebugReleasePhase.swift
//  Atlas
//

#if DEBUG
import Foundation

/// The state a release DEBUG scene starts the version in.
enum DebugReleasePhase: String, CaseIterable, Hashable, Sendable {
    case prepare
    /// 1.4 being prepared on iOS, and the Mac app's own 2.1 on the App Store.
    case prepareWithMac
    case waiting
    case review
    case pending
    case phased
    case paused
    case rejected
    case live
    /// Approved, and Apple is putting it on the App Store.
    case processing
    /// Accepted, but something else in the submission still needs a change.
    case accepted
    /// Only 1.3 is there, on the App Store: 1.4 isn't in App Store Connect.
    case notStarted
    /// 1.0, the app's first version, being prepared.
    case first

    /// App Store Connect's version state for it.
    var state: String {
        switch self {
        case .prepare, .prepareWithMac, .first: "PREPARE_FOR_SUBMISSION"
        case .waiting: "WAITING_FOR_REVIEW"
        case .review: "IN_REVIEW"
        case .pending: "PENDING_DEVELOPER_RELEASE"
        case .phased, .paused, .live, .notStarted: "READY_FOR_DISTRIBUTION"
        case .rejected: "REJECTED"
        case .processing: "PROCESSING_FOR_DISTRIBUTION"
        case .accepted: "ACCEPTED"
        }
    }
}
#endif
