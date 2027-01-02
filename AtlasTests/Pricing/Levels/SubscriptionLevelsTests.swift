//
//  SubscriptionLevelsTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The order of plans in a group: which levels a plan can take, what's
/// refused, and how a place reads.
@Suite("SubscriptionLevels")
struct SubscriptionLevelsTests {
    static func plan(_ id: String, _ current: Int?, to level: Int? = nil, isNew: Bool = false) -> SubscriptionLevelPlan {
        SubscriptionLevelPlan(
            id: id, name: id.capitalized, productID: "plus." + id, durationText: "1 month", current: isNew ? nil : current,
            level: level ?? current, isNew: isNew
        )
    }

    static func group(_ plans: [SubscriptionLevelPlan]) -> SubscriptionLevels {
        SubscriptionLevels(groupID: "grp1", groupName: "Plus", plans: plans)
    }

    @Test func aPlanMovesAmongAsManyLevelsAsThereArePlans() {
        let levels = Self.group([Self.plan("pro", 1), Self.plan("basic", 1)])
        #expect(levels.choices == 1...2)
        #expect(levels.choicesForNewPlan == 1...2, "Beside them, or below")
        #expect(levels.lowest == 1)
        #expect(Self.group([]).choicesForNewPlan == 1...1, "A group's first plan is at level 1")
        #expect(Self.group([Self.plan("pro", 1), Self.plan("basic", 4)]).choices == 1...4, "Levels App Store Connect has stay")
    }

    @Test func aLevelOutOfRangeOrLeftEmptyIsRefused() {
        let levels = Self.group([Self.plan("pro", 1), Self.plan("basic", 2)])
        #expect(levels.problems(for: ["pro": 1, "basic": 1]).isEmpty, "Plans may share a level")
        #expect(levels.problems(for: ["pro": 2, "basic": 1]).isEmpty, "They may swap")
        #expect(levels.problems(for: ["pro": 0, "basic": 3]) == [.outOfRange(plan: "Pro", last: 2), .outOfRange(plan: "Basic", last: 2)])
        #expect(levels.problems(for: ["pro": 2, "basic": 2]) == [.empty(level: 1)])
    }

    @Test func aGapAppStoreConnectHasAlreadyIsLeftAlone() {
        let levels = Self.group([Self.plan("pro", 1), Self.plan("plus", 1), Self.plan("basic", 3)])
        #expect(levels.problems(for: ["pro": 1, "plus": 1, "basic": 3]).isEmpty)
        #expect(levels.problems(for: ["pro": 3, "plus": 3, "basic": 3]) == [.empty(level: 1)], "Level 2 was empty before")
    }

    @Test func onlyPlansAppStoreConnectHasMove() {
        let levels = Self.group([Self.plan("pro", 1), Self.plan("basic", 2), Self.plan("new", 2, isNew: true)])
        #expect(levels.moved(by: ["pro": 1, "basic": 1, "new": 1]).map(\.id) == ["basic"])
    }

    @Test func aPlaceNamesThePlansAroundIt() {
        let pro = Self.plan("pro", 1), basic = Self.plan("basic", 2)
        #expect(SubscriptionLevelText.place(pro, in: Self.group([pro, basic])) == "Level 1 · above Basic")
        #expect(SubscriptionLevelText.place(basic, in: Self.group([pro, basic])) == "Level 2 · below Pro")
        let twin = Self.plan("annual", 1)
        #expect(SubscriptionLevelText.place(pro, in: Self.group([pro, twin])) == "Level 1 · same as Annual")
        #expect(SubscriptionLevelText.place(pro, in: Self.group([pro])) == "Level 1")
        #expect(SubscriptionLevelText.place(Self.plan("odd", nil), in: Self.group([])) == "Not set")
        #expect(SubscriptionLevelText.choice(2, in: Self.group([pro])) == "Level 2 · below the others")
        #expect(SubscriptionLevelText.choice(1, in: Self.group([pro])) == "Level 1 · same as Pro")
        #expect(SubscriptionLevelText.subscribers.count <= 110)
    }

    @Test func appStoreConnectsLevelsAreRead() throws {
        let answer = Data("""
        {"data": [{"type": "subscriptionGroups", "id": "grp1", "attributes": {"referenceName": "Plus"},
          "relationships": {"subscriptions": {"data": [{"type": "subscriptions", "id": "s1"}, {"type": "subscriptions", "id": "s2"}]}}}],
         "included": [
          {"type": "subscriptions", "id": "s1", "attributes": {"name": "Pro", "productId": "plus.pro", "state": "IN_REVIEW", "groupLevel": 1}},
          {"type": "subscriptions", "id": "s2", "attributes": {"name": "Basic", "productId": "plus.basic", "state": "APPROVED"}}]}
        """.utf8)
        let groups = try JSONDecoder().decode(PricingAPIDocument<SubscriptionGroupAttributes>.self, from: answer)
        let catalog = LivePricingMapper.catalog(groups: groups, inAppPurchases: [])
        #expect(catalog.products.map(\.groupLevel) == [1, nil])
        #expect(catalog.products.map(\.isWithAppReview) == [true, false])
    }
}
