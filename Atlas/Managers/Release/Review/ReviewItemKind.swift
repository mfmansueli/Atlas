//
//  ReviewItemKind.swift
//  Atlas
//

import Foundation

/// A kind of thing App Review takes in a submission, in the order Atlas
/// adds them: the version first, and a new group before its subscriptions
/// (`POST /v1/reviewSubmissionItems`, API 4.6.1). `other` is what Atlas
/// doesn't make (Game Center, background assets): read, never added.
enum ReviewItemKind: String, CaseIterable, Codable, Hashable, Sendable {
    case version
    case subscriptionGroup
    case subscription
    case inAppPurchase
    case productPage
    case event
    case pageTest
    case retentionMessage
    case image
    case video
    case other

    /// The item's relationship to it, and that resource's type.
    var reference: (relationship: String, type: String)? {
        switch self {
        case .version: ("appStoreVersion", "appStoreVersions")
        case .subscriptionGroup: ("subscriptionGroupVersion", "subscriptionGroupVersions")
        case .subscription: ("subscriptionVersion", "subscriptionVersions")
        case .inAppPurchase: ("inAppPurchaseVersion", "inAppPurchaseVersions")
        case .productPage: ("appCustomProductPageVersion", "appCustomProductPageVersions")
        case .event: ("appEvent", "appEvents")
        case .pageTest: ("appStoreVersionExperimentV2", "appStoreVersionExperiments")
        case .retentionMessage: ("retentionMessageVersion", "retentionMessageVersions")
        case .image: ("appAssetLibraryImage", "appAssetLibraryImages")
        case .video: ("appAssetLibraryVideo", "appAssetLibraryVideos")
        case .other: nil
        }
    }

    /// Relationships of things Atlas doesn't make, with what to call them.
    static let otherRelationships: [String] = [
        "backgroundAssetVersion", "gameCenterAchievementVersion", "gameCenterActivityVersion", "gameCenterChallengeVersion",
        "gameCenterLeaderboardSetVersion", "gameCenterLeaderboardVersion",
    ]

    /// Every relationship an item can have: what a read includes. A page
    /// test comes under either of its two names.
    static var relationships: [String] {
        allCases.compactMap { $0.reference?.relationship } + ["appStoreVersionExperiment"] + otherRelationships
    }

    /// The kind an item's relationship is for.
    init(relationship: String) {
        self = relationship == "appStoreVersionExperiment"
            ? .pageTest
            : Self.allCases.first { $0.reference?.relationship == relationship } ?? .other
    }

    /// The place in the order of adding.
    var order: Int { Self.allCases.firstIndex(of: self) ?? Self.allCases.count }

    /// "Game Center achievement", for what Atlas doesn't make.
    static func otherName(relationship: String) -> String {
        switch relationship {
        case "backgroundAssetVersion": String(localized: "Background assets", comment: "kind:label · something in a review, made outside Atlas")
        case "gameCenterAchievementVersion": String(localized: "Game Center achievement", comment: "kind:label · something in a review, made outside Atlas")
        case "gameCenterActivityVersion": String(localized: "Game Center activity", comment: "kind:label · something in a review, made outside Atlas")
        case "gameCenterChallengeVersion": String(localized: "Game Center challenge", comment: "kind:label · something in a review, made outside Atlas")
        case "gameCenterLeaderboardSetVersion", "gameCenterLeaderboardVersion":
            String(localized: "Game Center leaderboard", comment: "kind:label · something in a review, made outside Atlas")
        default: String(localized: "Something from App Store Connect", comment: "kind:label · something in a review, made outside Atlas")
        }
    }
}
