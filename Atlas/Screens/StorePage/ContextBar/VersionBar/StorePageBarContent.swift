//
//  StorePageBarContent.swift
//  Atlas
//

import Foundation

/// What the Store Page's version bar says and offers (README-DS §20's
/// table): one sentence about the version in view, and the one thing to do
/// from there. Worked out from the versions alone, so every case can be
/// checked without a page.
struct StorePageBarContent: Hashable, Sendable {
    /// The button that isn't about suggestions.
    enum Action: Hashable, Sendable {
        /// Edit for 1.4: starts the next version, or goes to it.
        case edit
        /// Write It for 1.4: the language in view, in the next version.
        case writeLanguage
        /// Cancel Submission… or Release 1.4 Now.
        case release
        /// See Why: the Overview's version card.
        case seeWhy
        case none
    }

    /// What the page knows besides the versions.
    struct Facts: Hashable, Sendable {
        /// The language in view; nil in Coverage, which shows them all.
        var language: StoreLocale?
        /// Whose page people using it see on the App Store.
        var languagePeopleSee: StoreLocale?
        /// "27 more in 5 other languages".
        var restText = ""
        /// Suggestions kept until the version can change again.
        var waiting = 0
    }

    let tone: VersionBarTone
    let title: String
    let text: String
    let action: Action
    /// Accept, Accept All Languages and the arrows: only where texts can
    /// change.
    let takesSuggestions: Bool

    init(_ context: StoreVersionContext, tab: StoreVersionTab, facts: Facts = Facts()) {
        guard tab == .next || context.isFirstVersion else {
            self.init(live: context, facts: facts)
            return
        }
        self.init(next: context, facts: facts)
    }

    // MARK: - Next Version

    private init(next context: StoreVersionContext, facts: Facts) {
        let number = context.nextNumber
        takesSuggestions = context.canEditTexts
        switch context.stage {
        case .notStarted, .writing:
            tone = .write
            action = .none
            if context.isFirstVersion {
                title = String(localized: "You’re writing \(number), your first version", comment: "kind:title · Store Page’s version bar")
                text = facts.restText.isEmpty
                    ? String(
                        localized: "Nothing is on the App Store yet. People see this after Apple approves it.",
                        comment: "kind:description · Store Page’s version bar, an app’s first version"
                    )
                    : facts.restText
            } else {
                title = String(localized: "You’re writing \(number)", comment: "kind:title · Store Page’s version bar")
                text = facts.restText.isEmpty
                    ? String(
                        localized: "Nobody sees it until you push it and Apple approves it.",
                        comment: "kind:description · Store Page’s version bar, the next version"
                    )
                    : facts.restText
            }
        case .waitingForApple, .inReview, .approvedWaitingForPerson, .approvedWaitingForApple, .rejected:
            tone = context.answerTone
            title = context.answerTitle ?? number
            action = Self.action(for: context)
            text = [Self.answerText(context), StoreVersionContext.waitingText(facts.waiting)].compactMap(\.self).joined(separator: " ")
        }
    }

    // MARK: - On the App Store

    private init(live context: StoreVersionContext, facts: Facts) {
        tone = .read
        takesSuggestions = false
        let number = context.nextNumber
        if let language = facts.language, let seen = facts.languagePeopleSee, seen != language {
            title = String(localized: "\(language.name) isn’t on the App Store yet")
            text = String(
                localized: "People see the \(seen.name) page, below.", comment: "kind:description · Store Page’s version bar, a language without a page"
            )
            action = context.canEditTexts ? .writeLanguage : .none
            return
        }
        title = String(localized: "This is what people see now", comment: "kind:title · Store Page’s version bar, on the App Store")
        if context.canEditTexts {
            action = .edit
            text = String(
                localized: "You can only change Promotional Text here. Everything else goes in \(number).",
                comment: "kind:description · Store Page’s version bar, on the App Store"
            )
        } else {
            action = .none
            text = String(
                localized: "You can only change Promotional Text here. The next version is with Apple.",
                comment: "kind:description · Store Page’s version bar, on the App Store while Apple has the next version"
            )
        }
    }

    // MARK: - With Apple

    private static func action(for context: StoreVersionContext) -> Action {
        if context.canCancelSubmission || context.canRelease { return .release }
        return context.stage == .rejected || context.isAccepted ? .seeWhy : .none
    }

    private static func answerText(_ context: StoreVersionContext) -> String {
        switch context.stage {
        case .rejected:
            String(localized: "Change what Apple asked for, then submit it again.", comment: "kind:description · Store Page’s version bar, after a rejection")
        case .approvedWaitingForPerson:
            String(
                localized: "It isn’t out yet. These texts go out when you release it.",
                comment: "kind:description · Store Page’s version bar, approved and the person’s to release"
            )
        case .approvedWaitingForApple where context.isAccepted:
            // Apple puts nothing of a submission on the App Store before it
            // has accepted all of it.
            String(
                localized: "It isn’t out yet. Something else you sent needs a change before these texts go out.",
                comment: "kind:description · Store Page’s version bar, version accepted, another item of the submission isn’t"
            )
        case .approvedWaitingForApple:
            String(
                localized: "It isn’t out yet. Apple puts these texts on the App Store with it.",
                comment: "kind:description · Store Page’s version bar, approved and Apple releases it"
            )
        case .notStarted, .writing, .waitingForApple, .inReview:
            if SampleStage.isOpen {
                SampleText.textsSubmitted
            } else if context.canCancelSubmission {
                String(
                    localized: "These are the texts you sent. To change one, cancel the submission first.",
                    comment: "kind:description · Store Page’s version bar, with App Review"
                )
            } else {
                String(localized: "These are the texts you sent.", comment: "kind:description · Store Page’s version bar, with Apple")
            }
        }
    }
}
