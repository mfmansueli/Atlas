//
//  VersionStatusSummary.swift
//  Atlas
//

import Foundation

/// The version's status in a line, for the sidebar's footer: "Version
/// 1.4 · Not submitted yet", with the one thing to do when there is one.
struct VersionStatusSummary: Hashable, Sendable {
    /// The dot's color.
    enum Tone: Hashable, Sendable {
        case neutral
        case active
        case good
        case warning
        case bad
    }

    /// The footer's button.
    enum Action: Hashable, Sendable {
        /// The Submit sheet.
        case submit
        /// Overview, with Apple's questions open.
        case answer
        /// Overview, asking to release it.
        case release
        /// Overview, where the card says what Apple wants.
        case fix

        var title: String {
            switch self {
            case .submit: String(localized: "Submit…")
            case .answer: String(localized: "Answer…", comment: "kind:button · the sidebar’s version card, Apple’s questions")
            case .release: String(localized: "Release…")
            case .fix: String(localized: "Fix…")
            }
        }
    }

    var versionString: String
    var text: String
    var tone: Tone
    /// "Submit…", "Answer…", "Release…" or "Fix…"; without one a click
    /// opens Overview.
    var action: Action?

    init(versionString: String, phase: ReleasePhase) {
        self.versionString = versionString
        switch phase {
        case .prepare:
            text = String(localized: "Not submitted yet")
            tone = .neutral
            action = .submit
        case .waitingForReview, .inReview:
            text = String(localized: "In review", comment: "kind:status · the sidebar’s version card")
            tone = .active
        case .rejected:
            text = String(localized: "Rejected", comment: "kind:status · the sidebar’s version card")
            tone = .bad
            action = .fix
        case .pendingDeveloperRelease:
            text = String(localized: "Approved", comment: "kind:status · the sidebar’s version card")
            tone = .good
            action = .release
        case .pendingAppleRelease:
            text = String(localized: "Approved", comment: "kind:status · the sidebar’s version card")
            tone = .good
        case let .phased(day, isPaused):
            text = isPaused ? String(localized: "Phased Release paused") : String(localized: "Rolling out · day \(day) of \(PhasedRelease.dayCount)")
            tone = isPaused ? .warning : .good
        case .live:
            text = String(localized: "On the App Store")
            tone = .good
        }
    }

    /// Before the status is read: what the Store Page's summary knows.
    init?(storePage: StorePageSummary?) {
        guard let versionString = storePage?.versionString else { return nil }
        self.versionString = versionString
        text = storePage?.versionState ?? ""
        tone = .neutral
    }

    /// "Version 1.4".
    var title: String {
        String(localized: "Version \(versionString)")
    }

    /// "Version 1.4, Not submitted yet", for VoiceOver.
    var accessibilityText: String {
        text.isEmpty ? title : "\(title), \(text)"
    }
}
