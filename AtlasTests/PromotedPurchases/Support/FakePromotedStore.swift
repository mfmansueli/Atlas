//
//  FakePromotedStore.swift
//  AtlasTests
//

import Foundation
import Synchronization
@testable import Atlas

/// A small App Store Connect that remembers: promotions with their order,
/// versions of purchases and the pictures in them. A push that stops half
/// way finds what it left, so a retry is tested against the real rules.
final class FakePromotedStore: PushTransport, ScreenshotUploadTransport {
    struct Picture {
        var id: String
        var fileName: String
        var delivery: String
    }

    struct Version {
        var id: String
        var number: Int
        var state: String
        var pictures: [Picture] = []
    }

    struct Promotion {
        var id: String
        var owner: PromotedPurchaseOwner
        var isEnabled = true
        var state = "APPROVED"
    }

    struct State {
        var promotions: [Promotion] = []
        /// By `PromotedPurchaseOwner.key`.
        var versions: [String: [Version]] = [:]
        var sent: [PushRequest] = []
        var uploads = 0
        var nextID = 1
        /// Fails the first write whose "METHOD path" contains this, once.
        var failsOnce: String?
        /// Apple takes one picture per version, the first one there.
        var takesOnePicture = false
    }

    private let state: Mutex<State>

    init(_ state: State = State()) {
        self.state = Mutex(state)
    }

    var now: State { state.withLock { $0 } }
    var sent: [String] { now.sent.map { "\($0.method.rawValue) \($0.path)" } }
    /// The purchases in the order people see them.
    var order: [PromotedPurchaseOwner] { now.promotions.map(\.owner) }

    func change(_ body: (inout State) -> Void) {
        state.withLock { body(&$0) }
    }

    // MARK: - Reads

    func fetch(_ path: String) async throws -> AppStoreConnectResponse {
        let state = now
        let plain = path.split(separator: "?").first.map(String.init) ?? path
        if plain.hasSuffix("/relationships/promotedPurchases") {
            return Self.answer(["data": state.promotions.map { ["type": "promotedPurchases", "id": $0.id] }])
        }
        if plain.hasPrefix("/v1/apps/"), plain.hasSuffix("/promotedPurchases") {
            return Self.answer(["data": state.promotions.map(Self.resource), "included": []])
        }
        if plain.hasSuffix("/promotedPurchase"), let owner = Self.owner(in: plain) {
            guard let promotion = state.promotions.first(where: { $0.owner == owner }) else { throw AppStoreConnectError.notFound(detail: nil) }
            return Self.answer(["data": Self.resource(promotion)])
        }
        if plain.hasSuffix("/versions"), let owner = Self.owner(in: plain) {
            return Self.versions(state.versions[owner.key] ?? [], kind: owner.kind)
        }
        if plain.contains("Images/"), let id = plain.split(separator: "/").last.map(String.init),
           let picture = state.versions.values.joined().flatMap(\.pictures).first(where: { $0.id == id })
        {
            return Self.answer(["data": Self.resource(picture, type: "subscriptionImages")])
        }
        return Self.answer(["data": []])
    }

    // MARK: - Writes

    func send(_ request: PushRequest) async throws -> AppStoreConnectResponse {
        try state.withLock { state in
            state.sent.append(request)
            if let failing = state.failsOnce, "\(request.method.rawValue) \(request.path)".contains(failing) {
                state.failsOnce = nil
                throw AppStoreConnectError.server(statusCode: 500, detail: nil)
            }
            return try Self.write(request, to: &state)
        }
    }

    func upload(_: ScreenshotUploadOperation, data: Data, progress: @escaping @Sendable (Int64) -> Void) async throws {
        state.withLock { $0.uploads += 1 }
        progress(Int64(data.count))
    }

    private static func write(_ request: PushRequest, to state: inout State) throws -> AppStoreConnectResponse {
        let id = request.path.split(separator: "/").last.map(String.init) ?? ""
        switch request.method {
        case .post where request.path == PromotedPurchaseCreate.path:
            guard let create = PromotedPurchaseCreate(request) else { throw AppStoreConnectError.unexpectedPayload }
            guard !state.promotions.contains(where: { $0.owner == create.owner }) else { throw AppStoreConnectError.server(statusCode: 409, detail: nil) }
            let promotion = Promotion(id: made("promotion", &state), owner: create.owner, state: "PREPARE_FOR_SUBMISSION")
            state.promotions.append(promotion)
            return answer(["data": resource(promotion)])
        case .post where request.path.hasSuffix("Versions"):
            let owner = try createdVersionOwner(request)
            let earlier = state.versions[owner.key] ?? []
            var version = Version(id: made("version", &state), number: (earlier.map(\.number).max() ?? 0) + 1, state: "PREPARE_FOR_SUBMISSION")
            version.pictures = earlier.last?.pictures.map { Picture(id: made("copy", &state), fileName: $0.fileName, delivery: $0.delivery) } ?? []
            state.versions[owner.key] = earlier + [version]
            return answer(["data": ["type": owner.kind.versionType, "id": version.id, "attributes": ["version": version.number, "state": version.state]]])
        case .post where request.path.hasSuffix("Images"):
            return try reserve(request, in: &state)
        case .patch where request.path.contains("Images/"):
            updatePicture(id, in: &state) { $0.delivery = "COMPLETE" }
        case .patch where request.path.hasSuffix("/relationships/promotedPurchases"):
            let ids = (PromotedRequestBody.object(request)?["data"] as? [[String: Any]] ?? []).compactMap { $0["id"] as? String }
            guard Set(ids) == Set(state.promotions.map(\.id)) else { throw AppStoreConnectError.server(statusCode: 409, detail: nil) }
            state.promotions = ids.compactMap { id in state.promotions.first { $0.id == id } }
        case .patch where request.path.hasPrefix(PromotedPurchaseCreate.path):
            for index in state.promotions.indices where state.promotions[index].id == id { state.promotions[index].isEnabled = true }
        case .delete where request.path.contains("Images/"):
            for key in state.versions.keys {
                for index in state.versions[key, default: []].indices { state.versions[key]?[index].pictures.removeAll { $0.id == id } }
            }
        case .delete:
            guard state.promotions.contains(where: { $0.id == id }) else { throw AppStoreConnectError.notFound(detail: nil) }
            state.promotions.removeAll { $0.id == id }
        default:
            throw AppStoreConnectError.server(statusCode: 404, detail: nil)
        }
        return answer([:])
    }

    private static func reserve(_ request: PushRequest, in state: inout State) throws -> AppStoreConnectResponse {
        guard let data = PromotedRequestBody.object(request)?["data"] as? [String: Any],
              let versionID = RetentionJSON.relatedID("version", of: data), let fileName = RetentionJSON.string("fileName", of: data),
              let key = state.versions.first(where: { $0.value.contains { $0.id == versionID } })?.key,
              let index = state.versions[key]?.firstIndex(where: { $0.id == versionID })
        else { throw AppStoreConnectError.unexpectedPayload }
        if state.takesOnePicture, state.versions[key]?[index].pictures.isEmpty == false { throw AppStoreConnectError.server(statusCode: 409, detail: nil) }
        let picture = Picture(id: made("picture", &state), fileName: fileName, delivery: "AWAITING_UPLOAD")
        state.versions[key]?[index].pictures.append(picture)
        let size = RetentionJSON.int("fileSize", of: data) ?? 0
        return answer(["data": [
            "type": "subscriptionImages", "id": picture.id,
            "attributes": ["uploadOperations": [[
                "method": "PUT", "url": "https://example.invalid/\(picture.id)", "offset": 0, "length": size,
                "requestHeaders": [["name": "Content-Type", "value": "image/png"]],
            ]]],
        ]])
    }

    // MARK: - Resources

    private static func made(_ name: String, _ state: inout State) -> String {
        defer { state.nextID += 1 }
        return "\(name)-\(state.nextID)"
    }

    private static func updatePicture(_ id: String, in state: inout State, _ change: (inout Picture) -> Void) {
        for (key, versions) in state.versions {
            for (index, version) in versions.enumerated() {
                guard let place = version.pictures.firstIndex(where: { $0.id == id }) else { continue }
                change(&state.versions[key, default: []][index].pictures[place])
            }
        }
    }

    private static func createdVersionOwner(_ request: PushRequest) throws -> PromotedPurchaseOwner {
        let data = PromotedRequestBody.object(request)?["data"] as? [String: Any] ?? [:]
        if let id = RetentionJSON.relatedID("subscription", of: data) { return PromotedPurchaseOwner(kind: .subscription, id: id) }
        if let id = RetentionJSON.relatedID("inAppPurchase", of: data) { return PromotedPurchaseOwner(kind: .inAppPurchase, id: id) }
        throw AppStoreConnectError.unexpectedPayload
    }

    private static func owner(in path: String) -> PromotedPurchaseOwner? {
        let parts = path.split(separator: "/").map(String.init)
        guard parts.count >= 3, let kind = PromotedPurchaseKind(ownerType: parts[1]) else { return nil }
        return PromotedPurchaseOwner(kind: kind, id: parts[2])
    }

    private static func resource(_ promotion: Promotion) -> [String: Any] {
        [
            "type": "promotedPurchases", "id": promotion.id,
            "attributes": ["enabled": promotion.isEnabled, "visibleForAllUsers": true, "state": promotion.state],
            "relationships": [
                promotion.owner.kind.promotionRelationship: ["data": ["type": promotion.owner.kind.ownerType, "id": promotion.owner.id]],
            ],
        ]
    }

    private static func resource(_ picture: Picture, type: String) -> [String: Any] {
        [
            "type": type, "id": picture.id,
            "attributes": ["fileName": picture.fileName, "assetToken": picture.fileName, "assetDeliveryState": ["state": picture.delivery]],
        ]
    }

    private static func versions(_ versions: [Version], kind: PromotedPurchaseKind) -> AppStoreConnectResponse {
        answer([
            "data": versions.map { version in
                [
                    "type": kind.versionType, "id": version.id, "attributes": ["version": version.number, "state": version.state],
                    "relationships": ["images": ["data": version.pictures.map { ["type": kind.imageType, "id": $0.id] }]],
                ] as [String: Any]
            },
            "included": versions.flatMap(\.pictures).map { resource($0, type: kind.imageType) },
        ])
    }

    private static func answer(_ object: [String: Any]) -> AppStoreConnectResponse {
        AppStoreConnectResponse(data: (try? JSONSerialization.data(withJSONObject: object)) ?? Data(), rateLimit: nil)
    }
}
