//
//  AppStoreConnectClient+ReviewItems.swift
//  Atlas
//

import Foundation

/// What App Review has, and what could go next: a submission's items, the
/// versions of the app's purchases with their texts and pictures, the
/// retention messages and the artwork nobody reviewed yet. Taking an item
/// out and marking a rejected one fixed are here too.
extension AppStoreConnectClient {
    /// The most pages read of any of these lists.
    private static let reviewPageLimit = 10

    // MARK: - Reading

    /// Everything in a submission, each with what it is
    /// (`GET /v1/reviewSubmissions/{id}/items`). Before, only the events
    /// were included, so a page's submission was never found.
    func reviewSubmissionItems(submissionID: String) async throws -> [ReviewSubmissionItem] {
        let names = ReviewItemKind.relationships
        let page = try await reviewDocument(of: "/v1/reviewSubmissions/\(submissionID)/items", query: [
            URLQueryItem(name: "include", value: names.joined(separator: ",")),
            URLQueryItem(name: "fields[reviewSubmissionItems]", value: (["state"] + names).joined(separator: ",")),
            URLQueryItem(name: "fields[appStoreVersions]", value: "versionString"),
            URLQueryItem(name: "fields[appEvents]", value: "referenceName"),
            URLQueryItem(name: "fields[appStoreVersionExperiments]", value: "name"),
            URLQueryItem(name: "limit", value: "200"),
        ])
        return page.data.compactMap { item in Self.reviewItem(item, in: page) }
    }

    static func reviewItem(_ item: ReviewAPIResource, in page: ReviewAPIDocument) -> ReviewSubmissionItem? {
        let found = ReviewItemKind.relationships.lazy.compactMap { name in item.related(name).first.map { (name: name, resource: $0) } }.first
        guard let found else { return nil }
        let kind = ReviewItemKind(relationship: found.name)
        let attributes = page.included(found.name, of: item).first?.attributes
        let name = kind == .other
            ? ReviewItemKind.otherName(relationship: found.name)
            : attributes?.versionString ?? attributes?.referenceName ?? attributes?.name
        return ReviewSubmissionItem(
            id: item.id, kind: kind, resourceID: found.resource.id,
            state: item.attributes?.state.flatMap(ReviewSubmissionItem.State.init(rawValue:)), name: name
        )
    }

    /// The app's subscription groups with their versions' numbers and
    /// states (`GET /v1/apps/{id}/subscriptionGroups?include=versions`).
    func reviewSubscriptionGroups(appID: String) async throws -> ReviewAPIDocument {
        try await reviewDocument(of: "/v1/apps/\(appID)/subscriptionGroups", query: [
            URLQueryItem(name: "include", value: "versions"),
            URLQueryItem(name: "fields[subscriptionGroups]", value: "referenceName,versions"),
            URLQueryItem(name: "fields[subscriptionGroupVersions]", value: "version,state"),
            URLQueryItem(name: "limit[versions]", value: "50"),
            URLQueryItem(name: "limit", value: "200"),
        ])
    }

    /// A group's subscriptions with their versions
    /// (`GET /v1/subscriptionGroups/{id}/subscriptions?include=versions`).
    func reviewSubscriptions(groupID: String) async throws -> ReviewAPIDocument {
        try await reviewDocument(of: "/v1/subscriptionGroups/\(groupID)/subscriptions", query: [
            URLQueryItem(name: "include", value: "versions"),
            URLQueryItem(name: "fields[subscriptions]", value: "name,productId,state,subscriptionPeriod,versions"),
            URLQueryItem(name: "fields[subscriptionVersions]", value: "version,state"),
            URLQueryItem(name: "limit[versions]", value: "50"),
            URLQueryItem(name: "limit", value: "200"),
        ])
    }

    /// The app's in-app purchases with their versions
    /// (`GET /v1/apps/{id}/inAppPurchasesV2?include=versions`).
    func reviewInAppPurchases(appID: String) async throws -> ReviewAPIDocument {
        try await reviewDocument(of: "/v1/apps/\(appID)/inAppPurchasesV2", query: [
            URLQueryItem(name: "include", value: "versions"),
            URLQueryItem(name: "fields[inAppPurchases]", value: "name,productId,state,inAppPurchaseType,versions"),
            URLQueryItem(name: "fields[inAppPurchaseVersions]", value: "version,state"),
            URLQueryItem(name: "limit[versions]", value: "50"),
            URLQueryItem(name: "limit", value: "200"),
        ])
    }

    /// A group's versions with their texts. A purchase's are read with
    /// their pictures (`PromotedPurchasesLoader`).
    func reviewGroupVersions(groupID: String) async throws -> [PurchaseVersion] {
        let page = try await reviewDocument(of: "/v1/subscriptionGroups/\(groupID)/versions", query: [
            URLQueryItem(name: "include", value: "localizations"),
            URLQueryItem(name: "limit[localizations]", value: "50"),
            URLQueryItem(name: "limit", value: "200"),
        ])
        return page.data.map { Self.reviewVersion($0, in: page) }
    }

    static func reviewVersion(_ resource: ReviewAPIResource, in page: ReviewAPIDocument) -> PurchaseVersion {
        let texts = page.included("localizations", of: resource).compactMap { localization in
            localization.attributes?.locale.map { ($0, localization.attributes) }
        }.map { locale, attributes in
            (locale, PurchaseVersion.Text(name: attributes?.name ?? "", detail: attributes?.description ?? attributes?.customAppName ?? ""))
        }
        return PurchaseVersion(
            id: resource.id, number: resource.attributes?.version ?? 0, state: resource.attributes?.state,
            texts: Dictionary(texts) { first, _ in first }
        )
    }

    /// The app's retention messages with their versions
    /// (`GET /v1/apps/{id}/retentionMessages?include=versions`).
    func reviewRetentionMessages(appID: String) async throws -> [ReviewMessage] {
        let page = try await reviewDocument(of: "/v1/apps/\(appID)/retentionMessages", query: [
            URLQueryItem(name: "include", value: "versions"),
            URLQueryItem(name: "limit[versions]", value: "50"),
            URLQueryItem(name: "limit", value: "200"),
        ])
        return page.data.compactMap { message in
            let version = page.included("versions", of: message)
                .filter { $0.attributes?.state.map(ReviewMessage.submittableStates.contains) == true }
                .max { ($0.attributes?.version ?? 0) < ($1.attributes?.version ?? 0) }
            return version.map {
                ReviewMessage(
                    id: message.id, name: message.attributes?.referenceName ?? "", versionID: $0.id, wasRejected: $0.attributes?.state == "REJECTED"
                )
            }
        }
    }

    /// Header and search artwork nobody sent to App Review yet, in the
    /// app's asset library.
    func reviewArtwork(appID: String) async throws -> [ReviewArtwork] {
        let libraryID = try await assetLibraryID(appID: appID)
        var artwork: [ReviewArtwork] = []
        for (path, type, isVideo) in [("images", "appAssetLibraryImages", false), ("videos", "appAssetLibraryVideos", true)] {
            let page = try await reviewDocument(of: "/v1/appAssetLibraries/\(libraryID)/\(path)", query: [
                URLQueryItem(name: "filter[category]", value: "CREATIVE_ASSETS"),
                URLQueryItem(name: "filter[state]", value: "PREPARE_FOR_SUBMISSION,READY_FOR_REVIEW"),
                URLQueryItem(name: "include", value: "placements"),
                URLQueryItem(name: "fields[\(type)]", value: "state,referenceName,placements"),
                URLQueryItem(name: "fields[appAssetLibraryPlacements]", value: "placementType"),
                URLQueryItem(name: "limit[placements]", value: "50"),
                URLQueryItem(name: "limit", value: "200"),
            ])
            artwork += page.data.compactMap { file in
                let places = page.included("placements", of: file).compactMap { $0.attributes?.placementType.flatMap(ReviewArtwork.Place.init(rawValue:)) }
                // An event's card or a message's picture goes with its owner.
                return places.isEmpty ? nil : ReviewArtwork(id: file.id, isVideo: isVideo, places: Set(places))
            }
        }
        return artwork
    }

    private func reviewDocument(of path: String, query: [URLQueryItem]) async throws -> ReviewAPIDocument {
        var document: ReviewAPIDocument = try await get(url(path, query: query))
        var pages = 1
        while let next = document.links?.next, pages < Self.reviewPageLimit {
            let page: ReviewAPIDocument = try await get(next)
            document.data += page.data
            document.included = (document.included ?? []) + (page.included ?? [])
            document.links = page.links
            pages += 1
        }
        return document
    }

    // MARK: - Writing

    /// Adds `part` to a submission; returns the item's id, to take it out
    /// again (`POST /v1/reviewSubmissionItems`).
    @discardableResult
    func addReviewSubmissionItem(_ part: ReviewItemPart, submissionID: String) async throws -> String {
        guard let reference = part.kind.reference else { throw AppStoreConnectError.unexpectedPayload }
        let document: [String: Any] = [
            "data": [
                "type": "reviewSubmissionItems",
                "relationships": [
                    "reviewSubmission": ["data": ["type": "reviewSubmissions", "id": submissionID]],
                    reference.relationship: ["data": ["type": reference.type, "id": part.resourceID]],
                ],
            ],
        ]
        let response = try await send(PushRequest(
            method: .post, path: "/v1/reviewSubmissionItems", body: JSONSerialization.data(withJSONObject: document)
        ))
        guard let object = try? JSONSerialization.jsonObject(with: response.data) as? [String: Any],
              let created = object["data"] as? [String: Any], let id = created["id"] as? String
        else { throw AppStoreConnectError.unexpectedPayload }
        return id
    }

    /// Takes an item out of a submission that isn't sent yet
    /// (`DELETE /v1/reviewSubmissionItems/{id}`).
    func deleteReviewSubmissionItem(id: String) async throws {
        _ = try await send(PushRequest(method: .delete, path: "/v1/reviewSubmissionItems/\(id)", body: nil))
    }

    /// Takes a rejected item out of a sent submission (`removed`), or says
    /// it's fixed (`resolved`) (`PATCH /v1/reviewSubmissionItems/{id}`).
    func updateReviewSubmissionItem(id: String, attribute: String) async throws {
        let document: [String: Any] = ["data": ["type": "reviewSubmissionItems", "id": id, "attributes": [attribute: true]]]
        _ = try await send(PushRequest(
            method: .patch, path: "/v1/reviewSubmissionItems/\(id)", body: JSONSerialization.data(withJSONObject: document)
        ))
    }
}
