//
//  SubscriptionLevelsChangeBuilderTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// An order of plans as one Review & Push change: a `PATCH` per plan that
/// moves, and the way back.
@Suite("SubscriptionLevelsChangeBuilder")
struct SubscriptionLevelsChangeBuilderTests {
    private typealias Model = SubscriptionLevelsTests
    private let builder = SubscriptionLevelsChangeBuilder(app: StoreApp(id: "app1", name: "Bruma", bundleID: "com.lima.bruma"))
    private let levels = Model.group([Model.plan("pro", 1), Model.plan("basic", 1), Model.plan("lite", 2)])

    private func attributes(_ request: PushRequest) throws -> [String: Any] {
        let data = try #require(PushPagedRead.body(of: request)?["data"] as? [String: Any])
        #expect(data["type"] as? String == "subscriptions")
        #expect(data["id"] as? String == request.path.split(separator: "/").last.map(String.init))
        return try #require(data["attributes"] as? [String: Any])
    }

    @Test func eachPlanThatMovesIsOnePatch() throws {
        let change = try #require(builder.change(levels: ["pro": 1, "basic": 2, "lite": 3], in: levels))
        #expect(change.id == "subscriptionLevels.grp1")
        #expect(change.requests.map(\.method) == [.patch, .patch])
        #expect(change.requests.map(\.path) == ["/v1/subscriptions/basic", "/v1/subscriptions/lite"], "Pro stays, so it isn't sent")
        #expect(try change.requests.map { try attributes($0)["groupLevel"] as? Int } == [2, 3])
        #expect(change.creation?.fields.map(\.oldValue) == ["Level 1", "Level 2"])
        #expect(change.creation?.fields.map(\.newValue) == ["Level 2", "Level 3"])
        #expect(change.creation?.detail == SubscriptionLevelText.subscribers)
        #expect(change.blockedReason == nil)
        #expect(!change.isPriceChange)
        #expect(SubscriptionLevelsChangeBuilder.levels(in: change) == ["basic": 2, "lite": 3])
    }

    @Test func undoingSendsTheOldLevels() throws {
        let change = try #require(builder.change(levels: ["pro": 1, "basic": 2, "lite": 2], in: levels))
        let back = change.restoreRequests.compactMap(SubscriptionLevelWrite.init)
        #expect(back.map(\.subscriptionID) == ["basic"])
        #expect(back.map(\.level) == [1])
        #expect(back.first?.checks == [.init(id: "basic", name: "Basic", old: 2, new: 1)])
    }

    @Test func aPlanWithoutALevelBeforeCantGoBackToNone() throws {
        let levels = Model.group([Model.plan("pro", 1), Model.plan("odd", nil)])
        let change = try #require(builder.change(levels: ["pro": 1, "odd": 2], in: levels))
        #expect(change.restoreRequests.isEmpty)
        #expect(change.creation?.fields.first?.oldValue == "Not set")
    }

    @Test func nothingMovingIsNoChange() {
        #expect(builder.change(levels: ["pro": 1, "basic": 1, "lite": 2], in: levels) == nil)
    }

    @Test func anOrderAppleWouldntKeepIsBlocked() throws {
        let change = try #require(builder.change(levels: ["pro": 2, "basic": 2, "lite": 2], in: levels))
        #expect(change.blockedReason == SubscriptionLevelProblem.empty(level: 1).message)
    }
}
