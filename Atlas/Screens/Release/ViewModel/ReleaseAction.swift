//
//  ReleaseAction.swift
//  Atlas
//

import Foundation

/// A write the version card can ask App Store Connect for, one at a time.
enum ReleaseAction: Hashable, Sendable {
    case cancelSubmission
    case releaseNow
    case pause
    case resume
    case releaseToEveryone
    case submitAgain

    /// The question asked before something that can't be taken back, or
    /// nil when it goes ahead.
    func confirmation(version: String) -> String? {
        switch self {
        case .cancelSubmission: String(localized: "Take \(version) back from App Review?")
        case .releaseNow: String(localized: "Release \(version) on the App Store now?")
        case .releaseToEveryone: String(localized: "Release \(version) to everyone now?")
        case .pause: String(localized: "Pause the release of \(version)?", comment: "kind:confirmation · Pause…, a phased release")
        case .resume, .submitAgain: nil
        }
    }

    /// What the confirmation says under its question. `takesMore`: the
    /// submission carries more than the version (In-App Events), and Apple
    /// takes all of it out.
    func consequence(version: String, takesMore: Bool = false) -> String {
        switch self {
        case .cancelSubmission:
            if takesMore {
                String(
                    localized: "\(version) and the events sent with it leave App Review. Submitting again starts the review over.",
                    comment: "kind:confirmation · Cancel Submission"
                )
            } else {
                String(
                    localized: "You can edit \(version) again. Submitting it later starts the review over.",
                    comment: "kind:confirmation · Cancel Submission"
                )
            }
        case .releaseNow:
            String(localized: "\(version) is live once Apple processes it. This can’t be undone.")
        case .releaseToEveryone:
            String(localized: "The phased release ends: everyone with automatic updates gets \(version). This can’t be undone.")
        case .pause:
            String(
                localized: "Automatic updates wait. Anyone can still download \(version). You can resume within 30 days.",
                comment: "kind:confirmation · Pause…, a phased release"
            )
        case .resume, .submitAgain:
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
        case .submitAgain: String(localized: "Submit Again")
        }
    }
}
