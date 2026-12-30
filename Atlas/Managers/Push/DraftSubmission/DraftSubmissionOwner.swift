//
//  DraftSubmissionOwner.swift
//  Atlas
//

import Foundation

/// What a queued change writes into, for the kinds of change Apple refuses
/// while it's in a draft submission. Apple rules out pictures and videos
/// for an app and everything but the reference name, prices and
/// availability for a product, so other texts of a page, an event or a
/// version aren't here.
enum DraftSubmissionOwner: Hashable, Sendable {
    /// Pictures of an App Store version, by its ID.
    case version(String)
    /// App Previews of an App Store version, by the language they go in.
    case versionLanguage(String)
    /// An In-App Event's card or details page.
    case event(String)
    /// A custom product page's own screenshots or App Previews.
    case page(String)
    /// In-App Texts, by what they belong to.
    case subscriptionGroup(String)
    case subscription(String)
    case inAppPurchase(String)
    /// A retention message's words or image.
    case retentionMessage(String)

    /// Nil for a change Apple takes at any time, or one that goes into
    /// something the push creates.
    init?(_ change: PendingChange) {
        guard change.dependsOn == nil, let owner = Self.media(change) ?? Self.inAppText(change) ?? Self.retention(change) else { return nil }
        self = owner
    }

    private static func media(_ change: PendingChange) -> DraftSubmissionOwner? {
        if let preview = AppPreviewHandChange.content(of: change) { return existing(preview.localizationID).map(versionLanguage) }
        for request in change.requests {
            if let push = ProductPageScreenshotsPush(request) { return existing(push.content.pageID).map(Self.page) }
            if InAppEventArtworkPush(request) != nil { return existing(change.groupID).map(Self.event) }
        }
        return nil
    }

    /// `storePage.<appID>.inApp.<group|product>.<resourceID>.…`
    /// (`InAppTextChangeBuilder`).
    private static func inAppText(_ change: PendingChange) -> DraftSubmissionOwner? {
        let prefix = "storePage.\(change.appID).inApp."
        guard change.section == .storePage, change.id.hasPrefix(prefix) else { return nil }
        let parts = change.id.dropFirst(prefix.count).split(separator: ".", omittingEmptySubsequences: false).map(String.init)
        guard parts.count > 1, let id = existing(parts[1]) else { return nil }
        if parts[0] == "group" { return .subscriptionGroup(id) }
        let isPurchase = change.requests.contains { $0.path.contains("/inAppPurchaseLocalizations") }
        return isPurchase ? .inAppPurchase(id) : .subscription(id)
    }

    /// A message whose words or image change; one that only goes to other
    /// subscriptions doesn't touch what's in the draft.
    private static func retention(_ change: PendingChange) -> DraftSubmissionOwner? {
        guard let id = existing(RetentionChangeBuilder.messageID(of: change)) else { return nil }
        let writesContent = change.requests.contains {
            $0.path.hasPrefix(RetentionRequests.localizationsPath) || $0.path.hasPrefix(RetentionRequests.versionsPath)
        }
        let createsMessage = change.requests.contains { $0.method == .post && $0.path == RetentionRequests.messagesPath }
        return writesContent && !createsMessage ? .retentionMessage(id) : nil
    }

    /// An ID App Store Connect gave; nil for a placeholder the push fills.
    private static func existing(_ id: String?) -> String? {
        guard let id, !id.isEmpty, !id.contains("{") else { return nil }
        return id
    }

    /// The submission item's relationship that names it.
    var relationship: String {
        switch self {
        case .version, .versionLanguage: "appStoreVersion"
        case .event: "appEvent"
        case .page: "appCustomProductPageVersion"
        case .subscriptionGroup: "subscriptionGroupVersion"
        case .subscription: "subscriptionVersion"
        case .inAppPurchase: "inAppPurchaseVersion"
        case .retentionMessage: "retentionMessageVersion"
        }
    }

    /// Where its versions are read, since a submission holds the version
    /// and not what it's of; nil when the ID is already the item's.
    var versionsPath: String? {
        switch self {
        case .version, .event: nil
        case let .versionLanguage(id):
            "/v1/appStoreVersionLocalizations/\(id)?include=appStoreVersion&fields[appStoreVersionLocalizations]=locale,appStoreVersion"
        case let .page(id): Self.path("/v1/appCustomProductPages/\(id)/appCustomProductPageVersions", "appCustomProductPageVersions")
        case let .subscriptionGroup(id): Self.path("/v1/subscriptionGroups/\(id)/versions", "subscriptionGroupVersions")
        case let .subscription(id): Self.path("/v1/subscriptions/\(id)/versions", "subscriptionVersions")
        case let .inAppPurchase(id): Self.path("/v2/inAppPurchases/\(id)/versions", "inAppPurchaseVersions")
        case let .retentionMessage(id): Self.path("/v1/retentionMessages/\(id)/versions", "retentionMessageVersions")
        }
    }

    private static func path(_ path: String, _ type: String) -> String {
        "\(path)?fields[\(type)]=state&limit=50"
    }
}
