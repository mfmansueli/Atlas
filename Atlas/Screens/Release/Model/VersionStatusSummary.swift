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

    /// `releaseDate` is the day Apple releases an approved version, when one
    /// was picked.
    init(versionString: String, phase: ReleasePhase, releaseDate: Date? = nil) {
        self.versionString = versionString
        switch phase {
        case .prepare:
            text = String(localized: "Not submitted yet")
            tone = .neutral
            action = .submit
        case .waitingForReview:
            text = String(localized: "Waiting for Review")
            tone = .active
        case .inReview:
            text = String(localized: "In Review")
            tone = .active
        case .accepted:
            text = String(
                localized: "Accepted, not out yet",
                comment: "kind:status · the sidebar’s version card; another item of the submission isn’t accepted"
            )
            tone = .active
        case .rejected:
            text = String(localized: "Rejected by App Review", comment: "kind:status · the sidebar’s version card")
            tone = .bad
            action = .fix
        case .pendingDeveloperRelease:
            text = String(localized: "Approved · ready to release", comment: "kind:status · the sidebar’s version card, the person releases it")
            tone = .good
            action = .release
        case .pendingAppleRelease:
            text = Self.appleReleaseText(on: releaseDate)
            tone = .good
        case let .phased(day, isPaused):
            text = isPaused ? String(localized: "Phased Release paused") : String(localized: "Rolling out · day \(day) of \(PhasedRelease.dayCount)")
            tone = isPaused ? .warning : .good
        case .live:
            text = String(localized: "On the App Store")
            tone = .good
        }
    }

    /// Ready to release would be wrong: Apple does it, on the day picked or
    /// within a day of approving.
    private static func appleReleaseText(on date: Date?) -> String {
        guard let date else {
            return String(localized: "Approved · Apple releases it", comment: "kind:status · the sidebar’s version card, nothing to do")
        }
        let day = date.formatted(.dateTime.day().month(.abbreviated))
        return String(localized: "Approved · out on \(day)", comment: "kind:status · the sidebar’s version card, Apple releases it that day: “Jan 12”")
    }

    /// The next version while only Atlas has it: "Version 1.4 · Not
    /// submitted yet". Nothing to submit from here before App Store Connect
    /// has it, so no button: a click opens Overview.
    init(draft: StoreVersionDraft) {
        self.init(versionString: draft.version.versionString, phase: .prepare)
        action = nil
    }

    /// Accepted, but Apple rejected `count` other things of its review.
    func holding(rejected count: Int) -> VersionStatusSummary {
        guard count > 0 else { return self }
        var summary = self
        summary.text = count == 1
            ? String(localized: "1 thing rejected", comment: "kind:status · the sidebar’s version card, something sent with the version")
            : String(localized: "\(count) things rejected", comment: "kind:status · the sidebar’s version card, things sent with the version")
        summary.tone = .bad
        summary.action = .fix
        return summary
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
