//
//  SentVersionBarContent.swift
//  Atlas
//

import Foundation

/// What the bar says over a page that went to Apple with the version: where
/// the version is (`StoreVersionContext+Words`, as on the Store Page), what
/// that means for the page, and how many suggestions wait until it can
/// change again. Nil while the page can change.
struct SentVersionBarContent: Hashable, Sendable {
    let tone: VersionBarTone
    let title: String
    let text: String
    let action: Action

    /// The one thing to do about it from here.
    enum Action: Hashable, Sendable {
        /// Cancel Submission… or Release 1.4 Now.
        case release
        /// See Why: the Overview's version card.
        case seeWhy
        /// Atlas can't: App Store Connect's website can.
        case openAppStoreConnect
        case none
    }

    /// `waiting` are suggestions, `shots` the screenshots made since that
    /// aren't pushed.
    init?(_ context: StoreVersionContext, page: SentVersionPage, waiting: Int = 0, shots: Int = 0) {
        guard context.next.apple != nil, Self.isShown(context, page: page) else { return nil }
        let sentence: String
        if context.stage.isWithApple {
            title = context.answerTitle ?? context.nextNumber
            tone = context.answerTone
            action = Self.action(for: context)
            sentence = Self.sentence(context, page: page)
        } else {
            // Ready for Review: texts can change, screenshots can't.
            let number = context.nextNumber
            title = String(localized: "\(number) is in a draft submission", comment: "kind:title · bar over Screenshots, version in Ready for Review")
            tone = .withApple
            action = .openAppStoreConnect
            sentence = String(
                localized: "Apple takes no screenshots for it now. Remove \(number) from the draft submission first.",
                comment: "kind:banner · Screenshots, version in Ready for Review"
            )
        }
        text = [sentence, StoreVersionContext.waitingText(waiting, shots: shots)].compactMap(\.self).joined(separator: " ")
    }

    private static func isShown(_ context: StoreVersionContext, page: SentVersionPage) -> Bool {
        switch page {
        case .screenshots: !context.canEditScreenshots
        case .general: context.stage.isWithApple
        }
    }

    private static func action(for context: StoreVersionContext) -> Action {
        if context.canCancelSubmission || context.canRelease { return .release }
        return context.isAccepted ? .seeWhy : .none
    }

    // MARK: - Sentences

    private static func sentence(_ context: StoreVersionContext, page: SentVersionPage) -> String {
        switch context.stage {
        case .approvedWaitingForPerson: approvedText(page)
        case .approvedWaitingForApple where context.isAccepted: acceptedText(page)
        case .approvedWaitingForApple: releasingText(page)
        case .notStarted, .writing, .rejected, .waitingForApple, .inReview: lockedText(page, canCancel: context.canCancelSubmission)
        }
    }

    private static func lockedText(_ page: SentVersionPage, canCancel: Bool) -> String {
        switch page {
        case .screenshots where SampleStage.isOpen: SampleText.screenshotsSubmitted
        case .general where SampleStage.isOpen: SampleText.onlyCopyright
        case .screenshots where canCancel:
            String(
                localized: "These are the screenshots you sent. To change one, cancel the submission first.",
                comment: "kind:banner · Screenshots, version with App Review"
            )
        case .screenshots:
            String(localized: "These are the screenshots you sent.", comment: "kind:banner · Screenshots, version with Apple")
        case .general where canCancel:
            String(
                localized: "Only Copyright can change now. To change the rest, cancel the submission first.",
                comment: "kind:banner · General page, version with App Review"
            )
        case .general:
            onlyCopyright
        }
    }

    private static func approvedText(_ page: SentVersionPage) -> String {
        switch page {
        case .screenshots:
            String(
                localized: "It isn’t out yet. These screenshots go out when you release it.",
                comment: "kind:banner · Screenshots, version approved and the person’s to release"
            )
        case .general:
            String(
                localized: "It isn’t out yet. This goes out when you release it. Only Copyright can change now.",
                comment: "kind:banner · General page, version approved and the person’s to release"
            )
        }
    }

    /// Apple puts nothing of a submission on the App Store before it has
    /// accepted all of it.
    private static func acceptedText(_ page: SentVersionPage) -> String {
        switch page {
        case .screenshots:
            String(
                localized: "It isn’t out yet. Something else you sent needs a change before these screenshots go out.",
                comment: "kind:banner · Screenshots, version accepted, another item of the submission isn’t"
            )
        case .general:
            String(
                localized: "It isn’t out yet. Something else you sent needs a change before this goes out. Only Copyright can change now.",
                comment: "kind:banner · General page, version accepted, another item of the submission isn’t"
            )
        }
    }

    private static func releasingText(_ page: SentVersionPage) -> String {
        switch page {
        case .screenshots:
            String(
                localized: "It isn’t out yet. Apple puts these screenshots on the App Store with it.",
                comment: "kind:banner · Screenshots, version approved and Apple releases it"
            )
        case .general:
            String(
                localized: "It isn’t out yet. Apple puts this on the App Store with it. Only Copyright can change now.",
                comment: "kind:banner · General page, version approved and Apple releases it"
            )
        }
    }

    private static var onlyCopyright: String {
        String(localized: "Only Copyright can change now.", comment: "kind:banner · General page, version with Apple")
    }
}
