//
//  ReviewPurchaseReader.swift
//  Atlas
//

import Foundation

/// The app's purchases as App Review sees them: each subscription,
/// in-app purchase and group whose newest version hasn't been approved,
/// with what's in it. Whether one is ready to submit is decided from its
/// versions (`PurchaseVersionHistory`), as in Pricing → Promoted.
struct ReviewPurchaseReader {
    let client: AppStoreConnectClient
    /// The pictures uploaded in the place of one Apple rejected.
    let ledger: PromotedPictureLedger

    struct Result: Sendable {
        var purchases: [ReviewPurchase] = []
        var approvedTypes: Set<ReviewPurchaseType> = []
        /// By each of their versions.
        var names: [ReviewItemPart: String] = [:]
        var replacedPictureIDs: Set<String> = []
    }

    func purchases(appID: StoreApp.ID) async throws -> Result {
        async let subscriptions = subscriptions(appID: appID)
        async let others = inAppPurchases(appID: appID)
        var all = try await subscriptions + others
        let approvedTypes = Set(all.filter(\.wasApproved).compactMap(\.type))
        var names: [ReviewItemPart: String] = [:]
        // A new group goes with its subscription, which names both.
        for purchase in all where purchase.kind != .subscriptionGroup || purchase.wasApproved {
            for id in purchase.versionIDs { names[ReviewItemPart(kind: purchase.kind, resourceID: id)] = purchase.name }
        }
        // What's inside is read only for what could go, and for what Apple
        // has while a replaced picture may be in it: seen in review, a
        // later rejection is about that one.
        let hasReplaced = await !ledger.pictureIDs.isEmpty
        let opened = all.indices.filter { all[$0].isOutOfReview || (hasReplaced && all[$0].history.next != nil) }
        let whole = try await ConcurrentReads.map(opened.map { all[$0] }) { try await filled($0) }
        for (index, purchase) in zip(opened, whole) { all[index] = purchase }
        await ledger.settle(all.flatMap(\.history.versions))
        return await Result(
            purchases: all.filter(\.isOutOfReview), approvedTypes: approvedTypes, names: names, replacedPictureIDs: ledger.pictureIDs
        )
    }

    // MARK: - Lists

    /// Every group, then its subscriptions.
    private func subscriptions(appID: StoreApp.ID) async throws -> [ReviewPurchase] {
        let groups = try await client.reviewSubscriptionGroups(appID: appID)
        let pages = try await ConcurrentReads.map(groups.data) { try await client.reviewSubscriptions(groupID: $0.id) }
        var all: [ReviewPurchase] = []
        for (group, page) in zip(groups.data, pages) {
            let own = Self.history(of: group, in: groups)
            let name = group.attributes?.referenceName ?? ""
            all.append(ReviewPurchase(kind: .subscriptionGroup, id: group.id, name: name, history: own, versionIDs: Self.versionIDs(of: group)))
            let shared = ReviewPurchase.Group(id: group.id, name: name, history: own, isApproved: own.live != nil)
            all += page.data.map { subscription in
                ReviewPurchase(
                    kind: .subscription, id: subscription.id, name: subscription.attributes?.name ?? subscription.attributes?.productId ?? "",
                    type: .autoRenewable, state: subscription.attributes?.state, history: Self.history(of: subscription, in: page), group: shared,
                    versionIDs: Self.versionIDs(of: subscription), period: Self.period(subscription.attributes?.subscriptionPeriod)
                )
            }
        }
        return all
    }

    private func inAppPurchases(appID: StoreApp.ID) async throws -> [ReviewPurchase] {
        let page = try await client.reviewInAppPurchases(appID: appID)
        return page.data.map { purchase in
            ReviewPurchase(
                kind: .inAppPurchase, id: purchase.id, name: purchase.attributes?.name ?? purchase.attributes?.productId ?? "",
                type: purchase.attributes?.inAppPurchaseType.flatMap(ReviewPurchaseType.init(rawValue:)), state: purchase.attributes?.state,
                history: Self.history(of: purchase, in: page), versionIDs: Self.versionIDs(of: purchase)
            )
        }
    }

    private static func versionIDs(of resource: ReviewAPIResource) -> [String] {
        resource.related("versions").map(\.id)
    }

    /// Its versions' numbers and states, all a list gives.
    private static func history(of resource: ReviewAPIResource, in page: ReviewAPIDocument) -> PurchaseVersionHistory {
        PurchaseVersionHistory(page.included("versions", of: resource).map { AppStoreConnectClient.reviewVersion($0, in: page) })
    }

    // MARK: - What's inside

    private func filled(_ purchase: ReviewPurchase) async throws -> ReviewPurchase {
        var purchase = purchase
        let versions = try await versions(of: purchase)
        if !versions.isEmpty { purchase.history = PurchaseVersionHistory(versions) }
        guard purchase.isOutOfReview, !purchase.wasApproved, let owner = Self.screenshotOwner(purchase.kind) else { return purchase }
        // New to Apple: its price, and the paywall's picture it needs. The
        // sheet still opens when either can't be read.
        purchase.hasReviewScreenshot = try? await hasReviewScreenshot(owner, id: purchase.id)
        if purchase.kind == .subscription, let price = try? await price(subscriptionID: purchase.id) {
            purchase.price = [price, purchase.period].compactMap(\.self).joined(separator: " ")
        }
        return purchase
    }

    /// Its versions with their texts, and their pictures when it can have
    /// some, read as Pricing → Promoted reads them.
    private func versions(of purchase: ReviewPurchase) async throws -> [PurchaseVersion] {
        guard let owner = purchase.owner else { return try await client.reviewGroupVersions(groupID: purchase.id) }
        return try await PromotedPurchasesLoader(transport: client).versions(of: owner)
    }

    private static func screenshotOwner(_ kind: ReviewItemKind) -> PurchaseReviewScreenshotOwner? {
        switch kind {
        case .subscription: .subscription
        case .inAppPurchase: .inAppPurchase
        default: nil
        }
    }

    private func hasReviewScreenshot(_ owner: PurchaseReviewScreenshotOwner, id: String) async throws -> Bool {
        do {
            let response = try await client.fetch(owner.currentPath(ownerID: id))
            let object = try? JSONSerialization.jsonObject(with: response.data) as? [String: Any]
            return PurchaseReviewScreenshotState(resource: object?["data"] as? [String: Any]) != .missing
        } catch AppStoreConnectError.notFound {
            return false
        }
    }

    /// Its price in the United States now: "$59.99".
    private func price(subscriptionID: String) async throws -> String? {
        let page = try await client.subscriptionPrices(subscriptionID: subscriptionID, territoryID: "USA")
        let current = page.data.first { $0.attributes.startDate == nil && $0.attributes.plan == .upfront } ?? page.data.first
        guard let point = current?.related("subscriptionPricePoint"),
              let text = page.includedByKey()[point]?.attributes?.customerPrice, let amount = Decimal(string: text)
        else { return nil }
        return amount.formatted(.currency(code: "USD"))
    }

    /// "a year", after a price.
    static func period(_ period: String?) -> String? {
        switch period {
        case "ONE_WEEK": String(localized: "a week", comment: "kind:other · after a price")
        case "ONE_MONTH": String(localized: "a month")
        case "TWO_MONTHS": String(localized: "every 2 months", comment: "kind:other · after a price")
        case "THREE_MONTHS": String(localized: "every 3 months", comment: "kind:other · after a price")
        case "SIX_MONTHS": String(localized: "every 6 months", comment: "kind:other · after a price")
        case "ONE_YEAR": String(localized: "a year")
        default: nil
        }
    }
}
