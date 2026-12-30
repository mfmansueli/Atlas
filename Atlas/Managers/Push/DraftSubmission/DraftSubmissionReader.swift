//
//  DraftSubmissionReader.swift
//  Atlas
//

import Foundation

/// Reads what's in an app's draft submissions, and takes something out of
/// one. Without a draft it's one request; the versions of a page or a
/// product are only read when a draft holds one of that kind.
struct DraftSubmissionReader: Sendable {
    let transport: any PushTransport

    private static let relationships = [
        "appStoreVersion", "appEvent", "appCustomProductPageVersion", "subscriptionGroupVersion", "subscriptionVersion", "inAppPurchaseVersion",
        "retentionMessageVersion",
    ]

    /// Which of `owners` are in a draft submission of the app.
    func drafts(of owners: Set<DraftSubmissionOwner>, appID: StoreApp.ID) async throws -> DraftSubmissionReading {
        guard !owners.isEmpty else { return DraftSubmissionReading() }
        let items = try await items(appID: appID)
        var reading = DraftSubmissionReading()
        for owner in owners {
            let candidates = items.filter { $0.relationship == owner.relationship }
            // One that can't be read doesn't hide the others.
            guard let ids = candidates.isEmpty ? [] : try? await resourceIDs(of: owner) else { continue }
            reading.read.insert(owner)
            reading.found[owner] = candidates.first { ids.contains($0.resourceID) }
        }
        return reading
    }

    /// Everything in the app's submissions nobody sent yet.
    private func items(appID: StoreApp.ID) async throws -> [DraftSubmissionItem] {
        let submissions = try await resources(
            "/v1/apps/\(appID)/reviewSubmissions?filter[state]=READY_FOR_REVIEW&fields[reviewSubmissions]=state&limit=20"
        )
        let names = Self.relationships.joined(separator: ",")
        var items: [DraftSubmissionItem] = []
        for submission in submissions {
            let found = try await resources(
                "/v1/reviewSubmissions/\(submission.id)/items?include=\(names)&fields[reviewSubmissionItems]=state,\(names)&limit=200"
            )
            items += found.compactMap { item in
                Self.relationships.lazy.compactMap { name in
                    item.id(of: name).map { DraftSubmissionItem(id: item.id, relationship: name, resourceID: $0) }
                }.first
            }
        }
        return items
    }

    private func resourceIDs(of owner: DraftSubmissionOwner) async throws -> Set<String> {
        switch owner {
        case let .version(id), let .event(id): [id]
        case .versionLanguage:
            try await Set(resources(owner.versionsPath ?? "").compactMap { $0.id(of: owner.relationship) })
        case .page, .subscriptionGroup, .subscription, .inAppPurchase, .retentionMessage:
            try await Set(resources(owner.versionsPath ?? "").map(\.id))
        }
    }

    /// Takes `item` out of its draft (`DELETE
    /// /v1/reviewSubmissionItems/{id}`). One that's out already is fine.
    func takeOut(_ item: DraftSubmissionItem) async throws {
        do {
            _ = try await transport.send(PushRequest(method: .delete, path: "/v1/reviewSubmissionItems/\(item.id)", body: nil))
        } catch AppStoreConnectError.notFound {}
    }

    // MARK: - Decoding

    private func resources(_ path: String) async throws -> [Resource] {
        try await JSONDecoder().decode(Document.self, from: transport.fetch(path).data).resources
    }

    private enum DataKey: String, CodingKey { case data }

    /// A list, or the one resource a language's read answers with.
    private struct Document: Decodable {
        var resources: [Resource]

        init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: DataKey.self)
            if let list = try? container.decode([Resource].self, forKey: .data) {
                resources = list
            } else {
                resources = try [container.decode(Resource.self, forKey: .data)]
            }
        }
    }

    private struct Resource: Decodable {
        var id: String
        var relationships: [String: Relationship]?

        func id(of relationship: String) -> String? { relationships?[relationship]?.data?.id }
    }

    /// Its `data` is one resource, a list or missing; only one counts.
    private struct Relationship: Decodable {
        var data: Reference?

        init(from decoder: any Decoder) throws {
            data = try? decoder.container(keyedBy: DataKey.self).decode(Reference.self, forKey: .data)
        }
    }

    private struct Reference: Decodable {
        var id: String
    }
}
