//
//  InAppTextsLoader.swift
//  Atlas
//

import Foundation

/// Reads the In-App Texts: every subscription group's name, each of their
/// subscriptions and every in-app purchase, with their localizations.
///
/// Since App Store Connect API 4.4.1 each one's texts live in numbered
/// versions, and the pre-4.4.1 localizations can't be written any more
/// (`ENTITY_ERROR.ATTRIBUTE.INVALID.UNMODIFIABLE`). So for each owner the
/// loader reads the version that takes edits and its localizations; with
/// none, the current texts, and the push makes a draft
/// (`InAppDraftWrite`). An owner App Store Connect has no versions for is
/// read and written the old way.
struct InAppTextsLoader: Sendable {
    let client: AppStoreConnectClient

    /// One owner's localizations and where App Store Connect keeps them.
    private struct OwnerTexts<Localization: Sendable>: Sendable {
        var localizations: [Localization]
        /// App Store Connect has no versions for it.
        var isLegacy = false
        var latestVersion: InAppTextVersionAttributes?
        var editableVersionID: String?

        func note(_ key: String, in content: inout InAppTextsContent) {
            if isLegacy { content.legacyOwners.insert(key) }
            if let latestVersion { content.latestVersions[key] = latestVersion }
            if let editableVersionID { content.editableVersions[key] = editableVersionID }
        }
    }

    private typealias GroupName = AppStoreConnectResource<SubscriptionGroupLocalizationAttributes>
    private typealias SubscriptionText = AppStoreConnectResource<SubscriptionLocalizationAttributes>

    /// One group's name and its subscriptions, with their localizations.
    private struct GroupTexts: Sendable {
        var name: OwnerTexts<GroupName>
        var subscriptions: [(AppStoreConnectResource<SubscriptionAttributes>, OwnerTexts<SubscriptionText>)]
    }

    /// The groups, the purchases and the products' texts are read a few at
    /// once and added in App Store Connect's order.
    func content(for app: StoreApp) async throws -> InAppTextsContent {
        var content = InAppTextsContent.empty
        async let purchasesRead = purchases(appID: app.id)
        let groups = try await client.subscriptionGroups(appID: app.id)
        content.groups = InAppTextGroup.all(groups.map { (resourceID: $0.id, name: $0.attributes.referenceName) })
        let groupTexts = try await ConcurrentReads.map(content.groups) { try await read($0) }
        for (group, texts) in zip(content.groups, groupTexts) {
            add(group, texts: texts, to: &content)
        }
        for (purchase, texts) in try await purchasesRead {
            let product = InAppTextProduct(id: purchase.attributes.productId, referenceName: purchase.attributes.name, kind: .inAppPurchase)
            texts.note(product.id, in: &content)
            content.add(product, resourceID: purchase.id, localizations: texts.localizations.map {
                .init(id: $0.id, locale: $0.attributes.locale, name: $0.attributes.name, description: $0.attributes.description)
            })
            content.note(product, reviewNote: purchase.attributes.reviewNote, state: purchase.attributes.state)
        }
        return content
    }

    /// Every in-app purchase with its texts.
    private func purchases(
        appID: String
    ) async throws -> [(AppStoreConnectResource<InAppPurchaseAttributes>, OwnerTexts<AppStoreConnectResource<InAppPurchaseLocalizationAttributes>>)] {
        let purchases = try await client.inAppPurchases(appID: appID)
        let texts = try await ConcurrentReads.map(purchases) { purchase in
            try await versioned(
                versions: { try await client.inAppPurchaseVersions(purchaseID: purchase.id) },
                ofVersion: { try await client.inAppPurchaseVersionLocalizations(versionID: $0) },
                current: { try await client.inAppPurchaseLocalizations(purchaseID: purchase.id) }
            )
        }
        return Array(zip(purchases, texts))
    }

    /// One group's name and its subscriptions.
    private func read(_ group: InAppTextGroup) async throws -> GroupTexts {
        let groupID = group.resourceID
        async let name = versioned(
            versions: { try await client.subscriptionGroupVersions(groupID: groupID) },
            ofVersion: { try await client.subscriptionGroupVersionLocalizations(versionID: $0) },
            current: { try await client.subscriptionGroupLocalizations(groupID: groupID) }
        )
        let subscriptions = try await client.subscriptions(groupID: groupID)
        let texts = try await ConcurrentReads.map(subscriptions) { subscription in
            try await versioned(
                versions: { try await client.subscriptionVersions(subscriptionID: subscription.id) },
                ofVersion: { try await client.subscriptionVersionLocalizations(versionID: $0) },
                current: { try await client.subscriptionLocalizations(subscriptionID: subscription.id) }
            )
        }
        return try await GroupTexts(name: name, subscriptions: Array(zip(subscriptions, texts)))
    }

    private func add(_ group: InAppTextGroup, texts: GroupTexts, to content: inout InAppTextsContent) {
        let subscriptions = texts.subscriptions
        let texts = texts.name
        texts.note(group.id, in: &content)
        for localization in texts.localizations {
            guard let locale = StoreLocaleCatalog.locale(code: localization.attributes.locale) else { continue }
            content.groupLocalizations[group.id, default: [:]][locale] = localization.id
            content.set(localization.attributes.name, column: "\(group.id).name", in: locale)
        }
        for (subscription, texts) in subscriptions {
            let attributes = subscription.attributes
            let product = InAppTextProduct(id: attributes.productId, referenceName: attributes.name, kind: .subscription, groupID: group.id)
            texts.note(product.id, in: &content)
            content.add(product, resourceID: subscription.id, localizations: texts.localizations.map {
                .init(id: $0.id, locale: $0.attributes.locale, name: $0.attributes.name, description: $0.attributes.description)
            })
            content.note(product, reviewNote: attributes.reviewNote, state: attributes.state)
        }
    }

    /// One owner's localizations: its editable version's, else the current
    /// ones. A versions list App Store Connect can't find marks the owner
    /// legacy.
    private func versioned<Localization: Sendable>(
        versions: () async throws -> [AppStoreConnectResource<InAppTextVersionAttributes>],
        ofVersion: (String) async throws -> [Localization],
        current: () async throws -> [Localization]
    ) async throws -> OwnerTexts<Localization> {
        let list: [AppStoreConnectResource<InAppTextVersionAttributes>]
        do {
            list = try await versions()
        } catch AppStoreConnectError.notFound {
            return try await OwnerTexts(localizations: current(), isLegacy: true)
        }
        let latest = list.max { ($0.attributes.version ?? 0) < ($1.attributes.version ?? 0) }?.attributes
        guard let editable = Self.editableVersion(in: list) else {
            return try await OwnerTexts(localizations: current(), latestVersion: latest)
        }
        return try await OwnerTexts(localizations: ofVersion(editable.id), latestVersion: latest, editableVersionID: editable.id)
    }

    /// The newest version that takes edits.
    static func editableVersion(in versions: [AppStoreConnectResource<InAppTextVersionAttributes>]) -> AppStoreConnectResource<InAppTextVersionAttributes>? {
        versions
            .filter { InAppTextsContent.editableVersionStates.contains($0.attributes.state ?? "") }
            .max { ($0.attributes.version ?? 0) < ($1.attributes.version ?? 0) }
    }
}
