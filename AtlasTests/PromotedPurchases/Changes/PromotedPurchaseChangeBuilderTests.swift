//
//  PromotedPurchaseChangeBuilderTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// One row per purchase added or stopped, one for the whole order, all
/// under "Pricing · Promoted".
@Suite("Promoted purchase changes")
struct PromotedPurchaseChangeBuilderTests {
    private typealias Data = PromotedTestData
    private typealias Builder = PromotedPurchaseChangeBuilder

    @Test func addingUploadsThePictureThenPromotes() throws {
        let change = Builder.add(Data.purchase(Data.annual), picture: Data.file(), appID: "app1")
        #expect(change.section == .subscriptionPricing)
        #expect(change.group == Builder.group)
        #expect(Builder.kind(of: change) == .add)
        #expect(Builder.owner(of: change) == Data.annual)
        #expect(change.requests.count == 2)
        let picture = try #require(change.requests.first.flatMap(PromotedPicturePush.init))
        #expect(picture.owner == Data.annual)
        #expect(picture.checksum == "sum-annual.png")
        #expect(change.requests.last.flatMap(PromotedPurchaseCreate.init) == PromotedPurchaseCreate(appID: "app1", owner: Data.annual))
        #expect(change.creation?.title.contains("Lumen Plus Annual") == true)
    }

    @Test func withAppStoreConnectsPictureItOnlyPromotes() {
        let change = Builder.add(Data.purchase(Data.lifetime), picture: nil, appID: "app1")
        #expect(change.requests.count == 1)
        #expect(Builder.picture(in: change) == nil)
        #expect(change.requests.first.flatMap(PromotedPurchaseCreate.init)?.owner == Data.lifetime)
    }

    @Test func aStopNamesThePromotion() {
        let change = Builder.stop(Data.purchase(Data.lifetime), promotionID: "p9", appName: "Lumen", appID: "app1")
        #expect(change.requests == [PushRequest(method: .delete, path: "/v1/promotedPurchases/p9", body: nil)])
        #expect(change.creation?.detail == "It leaves search and Lumen’s page. People can still buy it in the app.")
    }

    @Test func oneOrderChangeListsThemAll() {
        let owners = [Data.annual, Data.lifetime, Data.monthly]
        let change = Builder.order(owners.map(Data.purchase), before: owners.reversed().map(Data.purchase), appID: "app1")
        #expect(change.requests.count == 1)
        #expect(Builder.order(in: change) == owners)
        #expect(change.id == Builder.changeID(.order, appID: "app1"))
        for owner in owners { #expect(change.creation?.detail.contains(Data.name(owner)) == true) }
    }

    @Test func noTextClaimsAppleIsReviewing() {
        for hasPicture in [true, false] {
            for replaces in [true, false] {
                #expect(!Builder.pictureDetail(hasPicture: hasPicture, replacesLive: replaces).localizedCaseInsensitiveContains("in review"))
            }
        }
        #expect(Builder.pictureDetail(hasPicture: true, replacesLive: false).contains("once you submit it"))
    }

    @Test func aProposalWaitsAndSaysWhy() {
        let change = Builder.add(Data.purchase(Data.annual), picture: Data.file(), appID: "app1", source: .assistant(client: "Claude Code"))
        let proposed = Builder.proposed(change, why: "7 of 10 pick it.", layers: SuggestionLayers(details: "Last 28 days."))
        #expect(proposed.awaitingAcceptance != nil)
        #expect(proposed.isBlocked)
        #expect(proposed.creation?.detail == "7 of 10 pick it.")

        let accepted = Builder.accepted(proposed, replacesLive: false, appName: "Lumen")
        #expect(accepted.awaitingAcceptance == nil)
        #expect(accepted.creation?.detail == change.creation?.detail, "Now it says what the push does")
        #expect(accepted.layers?.details == "7 of 10 pick it.\nLast 28 days.")
        #expect(accepted.requests == change.requests)
        #expect(accepted.source == change.source)
    }

    @Test func otherChangesArentOurs() {
        let change = PendingChange(
            id: "price.1", appID: "app1", section: .subscriptionPricing, group: "", title: "", oldValue: "", newValue: "", source: .you, requests: []
        )
        #expect(!Builder.owns(change))
        #expect(Builder.kind(of: change) == nil)
    }
}
