//
//  ClaudeCodeRunPurpose.swift
//  Atlas
//

import Foundation

/// What a run started from Atlas is for: it names the run, picks
/// its permissions, and lets each screen find its own run.
enum ClaudeCodeRunPurpose: Hashable, Sendable {
    /// Setup's test, "List my apps in Atlas".
    case test
    /// Ask on a suggestion bar, e.g. "Store Page".
    case ask(area: String)
    case suggestEverything
    case autopilot
    /// Translate Missing on Store Page.
    case translation
    /// Translate captions in Screenshots.
    case captions
    case privacyScan
    /// Ask Claude Code… on an In-App Event's images and video.
    case eventArtwork(eventID: String)
    /// Make the Artwork…: Claude's three concepts for an event.
    case eventArtworkConcepts(eventID: String)
    /// Check in the Code: whether the app opens an event's deep link.
    case deepLinkCheck(eventID: String)
    /// Make It Work…: the app opens an event's deep link.
    case deepLinkWork(eventID: String)
    /// Add It to the Project on Export Compliance: the Info.plist key (or
    /// build setting) that answers the export compliance question for
    /// every build.
    case encryptionKey
    /// Make Screenshots for This Page…: a custom product page's own set.
    case pageScreenshots(pageName: String)
    /// Its three looks (A new look from Claude Design), in a session of
    /// their own so the plan's isn't taken for it.
    case pageLooks(pageName: String)
    /// Its screens captured again in the Simulator.
    case pageCaptures(pageName: String)
    /// Make Review Screenshots… in Pricing: App Review screenshots of the
    /// products missing one; `addsStoreKit` for Add StoreKit Configuration….
    case reviewScreenshots(addsStoreKit: Bool)
    /// Reply Automatically: replies to an app's new reviews (board 58).
    case autoReply
    /// Connect's hello (Settings → AI Assistants): Claude Code reads the
    /// app (and its project, when it has one) and introduces itself.
    case hello(readsProject: Bool)
    /// The assistant chat in the window's corner (board 69): one question,
    /// or a follow-up that resumes the chat's session.
    case chat
    /// Look for Improvements: an app's findings from Atlas's own checks,
    /// read and answered with suggestions, with nobody watching
    /// (`WatchCenter`).
    case watch
    /// Make a Grow Plan (board 99): up to five steps by impact, sent with
    /// `propose_plan`; nothing changes until the person accepts them.
    case growPlan
    /// Change the App… (board 100): Claude Code changes the app's code on
    /// a new branch of its project (`ChangeAppLink`), never main, never
    /// pushed.
    case changeApp(linkID: String)
    /// Make the Picture… (board 110): pictures for a promoted purchase to
    /// choose from.
    case promotedPicture(productID: String)

    /// Make Screenshots for This Page's sessions: the plan's, the looks'
    /// and the captures'.
    var isPageScreenshots: Bool {
        switch self {
        case .pageScreenshots, .pageLooks, .pageCaptures: true
        default: false
        }
    }

    /// "Suggest Everything", "Ask · Store Page".
    var title: String {
        switch self {
        case .test: String(localized: "Setup test")
        case let .ask(area): String(localized: "Ask · \(area)")
        case .suggestEverything: String(localized: "Suggest Everything")
        case .autopilot: String(localized: "Screenshot Autopilot")
        case .translation: String(localized: "Translate missing languages")
        case .captions: String(localized: "Translate captions")
        case .privacyScan: String(localized: "App Privacy scan")
        case .eventArtwork: String(localized: "Ask · In-App Event art")
        case .eventArtworkConcepts: String(localized: "In-App Event artwork")
        case .deepLinkCheck: String(localized: "Check an event’s deep link")
        case .deepLinkWork: String(localized: "Make an event’s deep link work")
        case .encryptionKey: String(localized: "Add the export compliance key")
        case let .pageScreenshots(pageName): String(localized: "Screenshots for “\(pageName)”")
        case let .pageLooks(pageName): String(localized: "Looks for “\(pageName)”")
        case let .pageCaptures(pageName): String(localized: "Captures for “\(pageName)”")
        case .reviewScreenshots: String(localized: "Review screenshots")
        case .autoReply: String(localized: "Replies to new reviews")
        case .hello: String(localized: "Connection hello")
        case .chat: String(localized: "Chat")
        case .watch: String(localized: "Look for Improvements", comment: "kind:label")
        case .growPlan: String(localized: "Grow plan", comment: "kind:label · a Claude Code run's name")
        case .changeApp: String(localized: "Change the app", comment: "kind:label · a Claude Code run's name")
        case .promotedPicture: String(localized: "Promoted purchase picture", comment: "kind:label · a Claude Code run's name")
        }
    }

    /// What an asking button's request is about, as the toolbar and the
    /// toast say it: "Store Page", "In-App Event art".
    var askSubject: String {
        switch self {
        case let .ask(area): area
        case .eventArtwork: String(localized: "In-App Event art")
        case .deepLinkCheck, .deepLinkWork: String(localized: "In-App Event deep link")
        case .encryptionKey: String(localized: "Export compliance key")
        case .pageScreenshots, .pageLooks, .pageCaptures: String(localized: "Custom Product Page screenshots")
        case .test, .suggestEverything, .autopilot, .translation, .captions, .privacyScan, .eventArtworkConcepts, .autoReply, .hello,
             .reviewScreenshots, .chat, .watch, .growPlan, .changeApp, .promotedPicture: title
        }
    }

    var permissions: ClaudeCodePermissions {
        switch self {
        case .test, .hello(readsProject: false): .atlasOnly
        case .chat: .chat
        case .hello(readsProject: true): .readProject
        case .autopilot: .autopilot
        case .eventArtwork, .eventArtworkConcepts: .eventArtwork
        case .deepLinkCheck: .deepLinkCheck
        case .deepLinkWork: .deepLinkWork
        case .encryptionKey: .encryptionKey
        case .changeApp: .changeApp
        case .promotedPicture: .promotedPicture
        case .pageCaptures: .pageCaptures
        case let .reviewScreenshots(addsStoreKit): addsStoreKit ? .reviewShotsStoreKit : .reviewShots
        case .ask, .suggestEverything, .translation, .captions, .privacyScan, .pageScreenshots, .pageLooks, .autoReply, .watch, .growPlan: .readProject
        }
    }
}
