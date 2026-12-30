//
//  SubmitPushScopeTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Which changes of Review & Push a review sends first: all of them with
/// the version, without it only those to what goes.
@MainActor
@Suite("Submit · what's pushed first")
struct SubmitPushScopeTests {
    typealias Fixtures = SubmitFixtures

    private static func change(_ id: String, _ section: AppWorkspaceSection) -> PendingChange {
        PendingChange(id: id, appID: "app", section: section, group: "", title: id, oldValue: "", newValue: "new", requests: [])
    }

    private static let description = change("storePage.app.version.v15.en-US.description", .storePage)
    private static let purchaseText = change("storePage.app.inApp.product.monthly.en-US.name", .storePage)
    private static let reviewNote = change("storePage.app.inAppReviewNote.monthly", .storePage)
    private static let price = change("price.monthly.MEX", .subscriptionPricing)
    private static let page = change("productPages.app.diary.en-US.promotionalText", .productPages)
    private static let event = change("inAppEvents.app.mood.details.territorySchedules", .inAppEvents)
    private static let message = change("retention.message.app.m1", .subscriptionPricing)
    private static let all = [description, purchaseText, reviewNote, price, page, event, message]

    private func first(_ facts: SubmitFacts) -> [PendingChange.ID] {
        Self.all.filter(facts.sendsFirst).map(\.id)
    }

    @Test func everythingGoesWithTheVersion() {
        #expect(first(Fixtures.facts()) == Self.all.map(\.id))
    }

    /// What's written for 1.5 stays in Review & Push, and so does an
    /// approved purchase's price.
    @Test func withoutItOnlyWhatIsChecked() {
        let facts = Fixtures.facts([Fixtures.monthly], version: nil)
        #expect(first(facts) == [Self.purchaseText.id, Self.reviewNote.id])
        #expect(first(Fixtures.facts([Fixtures.diary, Fixtures.mood], version: nil)) == [Self.page.id, Self.event.id])
        var unchecked = Fixtures.facts([Fixtures.diary, Fixtures.mood], version: nil)
        unchecked.leftOut = [Fixtures.mood.id]
        #expect(first(unchecked) == [Self.page.id])
    }

    @Test func aNewPurchaseTakesItsPrice() {
        #expect(first(Fixtures.facts([Fixtures.family], version: nil)).contains(Self.price.id))
    }

    /// A purchase's picture is in the version the review sends.
    @Test func aPurchaseTakesItsNewPicture() {
        let purchase = PromotedTestData.purchase(PromotedTestData.annual)
        let picture = PromotedPurchaseChangeBuilder.picture(PromotedTestData.file(), for: purchase, replacesLive: true, appID: "app")
        #expect(ReviewItemKind.subscription.isMade(by: picture))
        #expect(!ReviewItemKind.productPage.isMade(by: picture))
        let stop = PromotedPurchaseChangeBuilder.stop(purchase, promotionID: "p", appName: "Lumen", appID: "app")
        #expect(!ReviewItemKind.subscription.isMade(by: stop), "Leaving the App Store isn't in a review")
    }

    @Test func aRetentionMessageIsItsOwn() {
        #expect(ReviewItemKind.retentionMessage.isMade(by: Self.message))
        #expect(!ReviewItemKind.retentionMessage.isMade(by: Self.price))
        #expect(!ReviewItemKind.version.isMade(by: Self.description))
    }

    @Test func nothingCheckedSendsNothing() {
        var facts = Fixtures.facts([Fixtures.mood], version: nil)
        facts.leftOut = [Fixtures.mood.id]
        #expect(first(facts).isEmpty)
    }
}
