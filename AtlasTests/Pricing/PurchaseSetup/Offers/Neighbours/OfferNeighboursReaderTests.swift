//
//  OfferNeighboursReaderTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What an assistant's proposal reads of the app's other products, in one
/// request each, and that nothing read stops nothing.
@MainActor
@Suite("OfferNeighboursReader")
struct OfferNeighboursReaderTests {
    private static let monthly = product("sub1", "app.monthly", period: .oneMonth)
    private static let yearly = product("sub2", "app.yearly", period: .oneYear)
    private static let lifetime = product("iap1", "app.lifetime", period: nil)

    private static func product(_ id: String, _ productID: String, period: SubscriptionPeriod?) -> PricingProduct {
        PricingProduct(id: id, name: productID, productID: productID, period: period, isInAppPurchase: period == nil, reviewState: "Approved")
    }

    private static func catalog(_ products: [PricingProduct]) -> PricingCatalog {
        PricingCatalog(groups: [PricingProductGroup(id: "grp1", name: "Plus", isInAppPurchases: false, products: products)])
    }

    private static let groupAnswer = Data("""
    {"data":[
      {"id":"sub1","relationships":{"winBackOffers":{"data":[{"type":"winBackOffers","id":"wb1"}]}}},
      {"id":"sub2","relationships":{"winBackOffers":{"data":[{"type":"winBackOffers","id":"wb2"}]},
        "promotionalOffers":{"data":[{"type":"subscriptionPromotionalOffers","id":"po2"}]}}}
    ],"included":[
      {"type":"winBackOffers","id":"wb1","attributes":{"offerId":"own"}},
      {"type":"winBackOffers","id":"wb2","attributes":{"offerId":"yearly_back"}},
      {"type":"subscriptionPromotionalOffers","id":"po2","attributes":{"offerCode":"yearly_half"}}
    ]}
    """.utf8)

    @Test func theGroupsOfferIDsButTheSubscriptionsOwn() async {
        let transport = FakePushTransport(remote: [OfferNeighboursReader.groupPath(groupID: "grp1"): Self.groupAnswer])
        let neighbours = await OfferNeighboursReader(transport: transport).group(of: Self.monthly, in: Self.catalog([Self.monthly, Self.yearly]))
        #expect(neighbours.groupOfferIDs == ["yearly_back", "yearly_half"])
        #expect(neighbours.groupSubscriptionIDs == ["sub2"])
        #expect(transport.fetched.count == 1)
    }

    @Test func aSubscriptionAloneInItsGroupReadsNothing() async {
        let transport = FakePushTransport()
        let neighbours = await OfferNeighboursReader(transport: transport).group(of: Self.monthly, in: Self.catalog([Self.monthly]))
        #expect(neighbours == OfferNeighbours())
        #expect(transport.fetched.isEmpty)
    }

    @Test func theOtherInAppPurchasesCodes() async {
        let answer = Data("""
        {"data":[
          {"id":"iap1","relationships":{"offerCodes":{"data":[{"type":"inAppPurchaseOfferCodes","id":"c1"}]}}},
          {"id":"iap2","relationships":{"offerCodes":{"data":[{"type":"inAppPurchaseOfferCodes","id":"c2"},{"type":"inAppPurchaseOfferCodes","id":"c3"}]}}}
        ],"included":[
          {"type":"inAppPurchaseOfferCodes","id":"c1","attributes":{"name":"Own","active":true}},
          {"type":"inAppPurchaseOfferCodes","id":"c2","attributes":{"name":"Press","active":true}},
          {"type":"inAppPurchaseOfferCodes","id":"c3","attributes":{"name":"Old","active":false}}
        ]}
        """.utf8)
        let transport = FakePushTransport(remote: [OfferNeighboursReader.inAppPurchasesPath(appID: "1"): answer])
        let neighbours = await OfferNeighboursReader(transport: transport).inAppPurchases(besides: Self.lifetime, appID: "1")
        #expect(neighbours.inAppPurchaseCodeNames == ["Press", "Old"])
        #expect(neighbours.activeInAppPurchaseCodes == 1)
    }

    /// Apple still checks at the push.
    @Test func aFailedReadLeavesThemEmpty() async {
        let reader = OfferNeighboursReader(transport: FakePushTransport())
        #expect(await reader.inAppPurchases(besides: Self.lifetime, appID: "1") == OfferNeighbours())
        #expect(await reader.group(of: Self.monthly, in: Self.catalog([Self.monthly, Self.yearly])).groupOfferIDs.isEmpty)
    }

    /// Pricing has read them all: nothing is asked again.
    @Test func fromWhatPricingRead() {
        var other = PurchaseExtras()
        other.inAppPurchaseOfferCodes = [ExistingInAppPurchaseOfferCode(
            id: "c2", name: "Press", eligibilities: [.nonSpender],
            customCodes: [ExistingCustomCode(id: "cc1", code: "PRESS", numberOfCodes: 10)]
        )]
        let neighbours = OfferNeighbours(of: Self.monthly, in: Self.catalog([Self.monthly]), extras: ["iap2": other])
        #expect(neighbours.customCodes == ["PRESS"])
        #expect(neighbours.inAppPurchaseCodeNames == ["Press"])
        #expect(neighbours.activeInAppPurchaseCodes == 1)
    }
}
