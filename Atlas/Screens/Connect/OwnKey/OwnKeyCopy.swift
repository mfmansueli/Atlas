//
//  OwnKeyCopy.swift
//  Atlas
//

import Foundation

/// Board 113's words for connecting with the person's own (individual)
/// key, with their kinds (README-DS §27.2).
enum OwnKeyCopy {
    static let kindLabel = String(localized: "Kind of key", comment: "kind:label · Connect, the Team key / My own key switch")
    static let subtitle = String(
        localized: "Not an Admin? Your own key does what you can do in App Store Connect.",
        comment: "kind:description · Connect, under the title with My own key chosen"
    )
    static let onlyThingTitle = String(localized: "That’s the only thing it needs", comment: "kind:title · Connect, under your own key’s file")
    static let onlyThingMessage = String(localized: "Your own key has no Issuer ID.", comment: "kind:description · Connect, under your own key’s file")
    static let missingTitle = String(localized: "No key file in Downloads", comment: "kind:title")
    static let missingMessage = String(
        localized: "Make one, then come back. Atlas finds it.", comment: "kind:description · Connect, no own key in Downloads yet"
    )
    /// The three steps in App Store Connect.
    static var steps: [String] {
        [
            String(localized: "In App Store Connect, click your name → Edit Profile.", comment: "kind:description · making your own key, step 1"),
            String(localized: "Under Individual API Key, click Generate Key.", comment: "kind:description · making your own key, step 2"),
            String(localized: "Download the key file.", comment: "kind:description · making your own key, step 3"),
        ]
    }

    /// Generate Key isn't there for everyone.
    static let noButton = String(
        localized: "No Generate Key button? An Admin gives you “Generate Individual API Keys” in Users and Access.",
        comment: "kind:hint · Connect, under the steps to make your own key"
    )
    /// App Store Connect itself; the profile has no address of its own.
    static let appStoreConnectURL = URL(string: "https://appstoreconnect.apple.com/")!
}
