//
//  SampleNeed.swift
//  Atlas
//

import Foundation

/// What a person's own app needs for something the Sample App only shows
/// (README-DS §29).
enum SampleNeed: String, Identifiable, Hashable, Sendable {
    /// Autopilot's captures and artwork.
    case screenshots
    /// Change the App….
    case code

    var id: String { rawValue }

    var title: String {
        switch self {
        case .screenshots: String(localized: "Made earlier by Autopilot", comment: "kind:sheet-title")
        case .code: String(localized: "How a change to the app looks", comment: "kind:sheet-title")
        }
    }

    var detail: String {
        switch self {
        case .screenshots:
            String(localized: "It opened Lumen in Simulator, captured 5 screens and wrote the captions.", comment: "kind:sheet-text")
        case .code:
            String(localized: "This one lets Lumen finish a purchase that starts on the App Store.", comment: "kind:sheet-text")
        }
    }

    var needsTitle: String {
        switch self {
        case .screenshots: String(localized: "To make your own, Autopilot needs:", comment: "kind:label")
        case .code: String(localized: "To change your own app, Atlas needs:", comment: "kind:label")
        }
    }

    static var needs: [String] {
        [
            String(localized: "Your app’s Xcode project", comment: "kind:label · what a person's own app needs"),
            String(localized: "An assistant, like Claude Code", comment: "kind:label · what a person's own app needs"),
        ]
    }

    var footer: String {
        switch self {
        case .screenshots: SampleText.nothingReachesApple
        case .code: String(localized: "An example. No file on this Mac changes.", comment: "kind:label")
        }
    }
}
