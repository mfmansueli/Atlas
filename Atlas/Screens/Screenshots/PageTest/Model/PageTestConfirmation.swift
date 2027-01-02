//
//  PageTestConfirmation.swift
//  Atlas
//

import Foundation

/// What the page test asks before doing at Apple: what happens, to whom,
/// when, and how to undo it.
enum PageTestConfirmation: Hashable, Sendable {
    case stop
    case start
    /// A draft that isn't with App Review.
    case delete

    var title: String {
        switch self {
        case .stop: String(localized: "Stop this test?", comment: "kind:sheet-title · page test")
        case .start: String(localized: "Start this test now?", comment: "kind:sheet-title · page test")
        case .delete: String(localized: "Delete this test?", comment: "kind:sheet-title · page test")
        }
    }

    var message: String {
        switch self {
        case .stop:
            String(localized: "Everyone goes back to your page now. Nothing else changes.", comment: "kind:sheet-body · page test")
        case .start:
            String(
                localized: "People on iPhone and iPad start seeing the versions. It ends after 90 days, or when you stop it.",
                comment: "kind:sheet-body · page test"
            )
        case .delete:
            String(localized: "Its versions are removed from App Store Connect. Your page doesn’t change.", comment: "kind:sheet-body · page test")
        }
    }

    /// How to undo it.
    var undo: String {
        switch self {
        case .stop:
            String(localized: "You can’t start it again. Its results stay in App Store Connect.", comment: "kind:safety-line · page test")
        case .start:
            String(localized: "You can stop it any day.", comment: "kind:safety-line · page test")
        case .delete:
            String(localized: "You can’t undo this.", comment: "kind:safety-line · page test")
        }
    }

    var buttonTitle: String {
        switch self {
        case .stop: String(localized: "Stop Test", comment: "kind:button · page test")
        case .start: String(localized: "Start the Test", comment: "kind:button · page test")
        case .delete: String(localized: "Delete Test", comment: "kind:button · page test")
        }
    }

    /// What didn't happen, before Apple's reason.
    var failure: String {
        switch self {
        case .stop: String(localized: "The test didn’t stop.", comment: "kind:error · page test")
        case .start: String(localized: "The test didn’t start.", comment: "kind:error · page test")
        case .delete: String(localized: "The test wasn’t deleted.", comment: "kind:error · page test")
        }
    }

    /// The toast once it's done.
    var done: String {
        switch self {
        case .stop: String(localized: "Test stopped. Everyone sees your page now.", comment: "kind:toast · page test")
        case .start: String(localized: "Test started.", comment: "kind:toast · page test")
        case .delete: String(localized: "Test deleted.", comment: "kind:toast · page test")
        }
    }

    /// It takes something away: its button is red.
    var isDestructive: Bool { self == .delete }
}
