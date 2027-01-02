//
//  SubscriptionLevelWriteTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Pushing an order of plans: every plan is read before any moves, Apple
/// gets `groupLevel` alone, and a refusal says which plan stayed.
@MainActor
@Suite("SubscriptionLevelWrite")
struct SubscriptionLevelWriteTests {
    private typealias Model = SubscriptionLevelsTests
    private let queue = ChangeQueue()
    private let app = StoreApp(id: "app1", name: "Bruma", bundleID: "com.lima.bruma")

    /// Pro goes to 2 and Basic to 1.
    private func swap() throws -> PendingChange {
        let levels = Model.group([Model.plan("pro", 1), Model.plan("basic", 2)])
        return try #require(SubscriptionLevelsChangeBuilder(app: app).change(levels: ["pro": 2, "basic": 1], in: levels))
    }

    private func answer(_ level: Int) -> Data {
        Data(#"{"data": {"type": "subscriptions", "id": "s", "attributes": {"groupLevel": \#(level)}}}"#.utf8)
    }

    private func push(_ change: PendingChange, via transport: FakePushTransport) async throws -> PushItemStatus {
        let controller = PushController(queue: queue, history: PushHistory(), transport: transport)
        queue.upsert(change)
        controller.push(queue.changes)
        await controller.waitUntilFinished()
        return try #require(controller.items.first).status
    }

    @Test func everyPlanIsReadBeforeTheFirstMoves() async throws {
        let transport = FakePushTransport(remote: [
            SubscriptionLevelWrite.levelPath("pro"): answer(1), SubscriptionLevelWrite.levelPath("basic"): answer(2),
        ])
        #expect(try await push(swap(), via: transport) == .done)
        #expect(transport.fetched == [SubscriptionLevelWrite.levelPath("pro"), SubscriptionLevelWrite.levelPath("basic")])
        #expect(transport.sent.map(\.path) == ["/v1/subscriptions/pro", "/v1/subscriptions/basic"])
        for (request, level) in zip(transport.sent, [2, 1]) {
            let body = try #require(PushPagedRead.body(of: request))
            #expect(Array(body.keys) == ["data"], "Atlas's own notes stay here")
            let data = try #require(body["data"] as? [String: Any])
            #expect((data["attributes"] as? [String: Any])?.keys.sorted() == ["groupLevel"])
            #expect((data["attributes"] as? [String: Any])?["groupLevel"] as? Int == level)
        }
    }

    @Test func aPlanAlreadyThereGoesOn() async throws {
        let transport = FakePushTransport(remote: [
            SubscriptionLevelWrite.levelPath("pro"): answer(2), SubscriptionLevelWrite.levelPath("basic"): answer(2),
        ])
        #expect(try await push(swap(), via: transport) == .done, "An earlier push moved Pro and stopped")
    }

    @Test func aPlanMovedMeanwhileStopsBeforeAnythingIsSent() async throws {
        let transport = FakePushTransport(remote: [
            SubscriptionLevelWrite.levelPath("pro"): answer(1), SubscriptionLevelWrite.levelPath("basic"): answer(3),
        ])
        guard case let .failed(message) = try await push(swap(), via: transport) else {
            Issue.record("It should stop")
            return
        }
        #expect(message.contains("Basic is at another level in App Store Connect now (Level 3)"))
        #expect(transport.sent.isEmpty)
        #expect(queue.changes.count == 1, "It stays in Review & Push")
    }

    @Test func aPlanAppReviewHasSaysSo() async throws {
        let refusal = AppStoreConnectError.rejected(
            statusCode: 409, code: "ENTITY_ERROR.ATTRIBUTE.INVALID.UNMODIFIABLE", detail: "The attribute 'groupLevel' can not be modified."
        )
        let transport = FakePushTransport(failures: ["/v1/subscriptions/pro": refusal], remote: [
            SubscriptionLevelWrite.levelPath("pro"): answer(1), SubscriptionLevelWrite.levelPath("basic"): answer(2),
        ])
        guard case let .failed(message) = try await push(swap(), via: transport) else {
            Issue.record("It should fail")
            return
        }
        #expect(message.contains("Apple didn’t let Pro move"))
    }

    @Test func otherPatchesArentLevels() {
        let rename = PushPagedRead.request(.patch, "/v1/subscriptions/pro", ["data": ["attributes": ["name": "Pro"]]])
        #expect(SubscriptionLevelWrite(rename) == nil)
        let group = PushPagedRead.request(.patch, "/v1/subscriptionGroups/grp1", ["data": ["attributes": ["groupLevel": 1]]])
        #expect(SubscriptionLevelWrite(group) == nil)
    }
}
