//
//  ReleaseAction.swift
//  Atlas
//

import Foundation

/// A write the version card can ask App Store Connect for, one at a time.
/// Sending something to App Review isn't one: that's the Submit sheet's.
enum ReleaseAction: Hashable, Sendable {
    case cancelSubmission
    case releaseNow
    case pause
    case resume
    case releaseToEveryone

    /// The question asked before something that can't be taken back, or
    /// nil when it goes ahead.
    func confirmation(version: String) -> String? {
        switch self {
        case .cancelSubmission: CancelSubmissionQuestion(name: version).title
        case .releaseNow: String(localized: "Release \(version) on the App Store now?")
        case .releaseToEveryone: String(localized: "Release \(version) to everyone now?")
        case .pause: String(localized: "Pause the release of \(version)?", comment: "kind:confirmation · Pause…, a phased release")
        case .resume: nil
        }
    }

    /// What the confirmation says under its question; Cancel Submission's
    /// depends on what else is in the review (`CancelSubmissionQuestion`).
    func consequence(version: String) -> String {
        switch self {
        case .cancelSubmission:
            CancelSubmissionQuestion(name: version).message
        case .releaseNow:
            String(localized: "\(version) is on the App Store once Apple processes it. This can’t be undone.", comment: "kind:sheet-body · Release Now")
        case .releaseToEveryone:
            String(localized: "The phased release ends: everyone with automatic updates gets \(version). This can’t be undone.")
        case .pause:
            String(
                localized: "Automatic updates wait. Anyone can still download \(version). You can resume within 30 days.",
                comment: "kind:confirmation · Pause…, a phased release"
            )
        case .resume:
            ""
        }
    }

    func confirmTitle(version: String) -> String {
        switch self {
        case .cancelSubmission: String(localized: "Cancel Submission")
        case .releaseNow: String(localized: "Release \(version) Now")
        case .releaseToEveryone: String(localized: "Release to Everyone")
        case .pause: String(localized: "Pause")
        case .resume: String(localized: "Resume")
        }
    }
}
