//
//  OfferEndingsTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// "Stayed at full price" is of the offers that ended: people still inside
/// one haven't decided.
@Suite("Analytics · offers that ended")
struct OfferEndingsTests {
    private typealias Rows = ReportsTestData

    @Test func peopleStillInTheOfferAreLeftOut() throws {
        let archive = Rows.archive([.subscriptionEvents: [
            Rows.event(3, grouping: "Offer Starts", subType: "Offer Code Starts", offerType: "Offer Code", offer: "PODCAST", count: 200),
            Rows.event(
                3, grouping: "Paid Subscriptions from Offers", subType: "Full Price from Offer Code", offerType: "Offer Code", offer: "PODCAST", count: 40
            ),
            Rows.event(3, grouping: "Voluntary Churn", subType: "Voluntary Churn from Offer Code", offerType: "Offer Code", offer: "PODCAST", count: 10),
            Rows.event(3, grouping: "Voluntary Churn", subType: "Voluntary Churn from Paid", count: 500),
        ]])
        let last = try #require(archive.lastDay(.subscriptionEvents))
        let report = try #require(LifecycleReport.make(archive, period: AnalyticsPeriod(ending: last, length: 28)))
        let offer = try #require(report.offers.first)
        #expect(offer.started == 200)
        #expect(offer.rate.fraction == 0.8)
        #expect(report.offerAverage == 0.8)
    }
}
