//
//  TourStep.swift
//  Atlas
//

import Foundation

/// The first-run tour's tips (board 63), one at a time, in order: the app
/// switcher, the sections, the Autopilot bar, Review & Push, the
/// sidebar's Settings row and, last, Overview's version card (board
/// 105): “Start here”.
enum TourStep: Int, CaseIterable, Identifiable, Hashable, Sendable {
    case apps
    case sections
    case autopilot
    case reviewPush
    case settings
    case startHere

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .apps: String(localized: "Your apps are here")
        case .sections: String(localized: "Each section is a part of your App Store page")
        case .autopilot: String(localized: "Autopilot can do a section for you", comment: "kind:tour-tip")
        case .reviewPush: String(localized: "Your changes wait here", comment: "kind:tour-tip")
        case .settings: String(localized: "Settings are always here")
        case .startHere: String(localized: "Start here", comment: "kind:tour-tip")
        }
    }

    var text: String {
        switch self {
        case .apps:
            String(localized: "Click to switch apps. The last line shows when another app has suggestions.")
        case .sections:
            String(localized: "A purple number counts the suggestions waiting there. Overview shows them all.")
        // Before any assistant is connected (board 102): what it needs,
        // not an assistant the person doesn't have.
        case .autopilot:
            String(
                localized: "Connect an assistant in Settings and it fills this section for you. Or do it by hand.",
                comment: "kind:tour-tip"
            )
        case .reviewPush:
            String(
                localized: "What you accept or edit goes out when you push it. Replies and submissions have buttons of their own.",
                comment: "kind:tour-tip"
            )
        case .settings:
            String(localized: "Connect your assistant, add accounts and choose notifications. ⌘, opens it too.")
        case .startHere:
            String(
                localized: "This card always says where your version is and the one thing to do next.",
                comment: "kind:tour-tip"
            )
        }
    }

    /// The tip's symbol (board 63 after the SF Symbols pass): what the tip
    /// points at, as the app draws it.
    var systemImage: String {
        switch self {
        case .apps: "apps.iphone"
        case .sections: "sidebar.left"
        case .autopilot: "sparkles"
        case .reviewPush: "arrow.up.circle"
        case .settings: "gearshape"
        case .startHere: "checkmark.circle"
        }
    }

    /// 1 for the first tip.
    var number: Int { rawValue + 1 }

    /// "1 of 5".
    var countText: String {
        String(localized: "\(number) of \(Self.allCases.count)")
    }

    /// The tip after this one; nil after the last.
    var next: TourStep? { TourStep(rawValue: rawValue + 1) }

    var isLast: Bool { next == nil }

    /// "Next", or "Done" on the last tip.
    var nextTitle: String {
        isLast ? String(localized: "Done") : String(localized: "Next")
    }

    /// "Skip the Tour"; on the Settings tip "Connect an Assistant…", which
    /// ends the tour on Settings → AI Assistants; none on the last tip,
    /// which only has Done.
    var alternativeTitle: String? {
        switch self {
        case .settings: String(localized: "Connect an Assistant…")
        case .startHere: nil
        default: String(localized: "Skip the Tour")
        }
    }

    /// The tip's second button opens Settings on AI Assistants.
    var alternativeConnectsAssistant: Bool { self == .settings }
}
