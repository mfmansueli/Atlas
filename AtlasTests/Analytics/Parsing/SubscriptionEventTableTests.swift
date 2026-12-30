//
//  SubscriptionEventTableTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Apple's own event names, from its table of subscription events.
@Suite("Analytics · Apple's subscription event names")
struct SubscriptionEventTableTests {
    @Test(arguments: [
        ("Start Introductory Offer", SubscriptionEventKind.trialStart),
        ("Start Introductory Price", .trialStart),
        ("Paid Subscription from Introductory Offer", .paidFromTrial),
        ("Upgrade from Introductory Offer", .paidFromTrial),
        ("Subscribe", .paidStart),
        ("Start Offer Code", .offerStart),
        ("Paid Subscription from Offer Code", .paidFromOffer),
        ("Paid Subscription from Win-Back Offer with Upgrade", .paidFromOffer),
        ("Renew", .renewal),
        ("Renewal from Billing Retry", .renewal),
        ("Cancel", .cancellation),
        ("Canceled from Billing Retry", .cancellation),
        ("Refund", .refund),
        ("Reactivate", .reactivation),
        ("Reactivation to Offer Code", .reactivation),
    ])
    func eachNameIsWhatAppleSaysItIs(name: String, kind: SubscriptionEventKind) {
        #expect(SubscriptionEventKind(event: name) == kind)
    }

    /// A trial Apple couldn't charge hasn't paid.
    @Test(arguments: [
        ("Billing Retry from Introductory Offer", SubscriptionEventKind.billingRetry),
        ("Grace Period from Introductory Offer", .gracePeriod),
        ("Introductory Offer from Billing Retry", .other),
        ("Renewal Extension of Introductory Offer", .other),
        ("Promotional Offer from Introductory Offer", .other),
    ])
    func aTrialWithABillingProblemIsntPaid(name: String, kind: SubscriptionEventKind) {
        #expect(SubscriptionEventKind(event: name) == kind)
        #expect(SubscriptionEventKind(event: name) != .paidFromTrial)
    }

    @Test func capitalsAndSpacesDontMatter() {
        #expect(SubscriptionEventKind(event: " paid subscription from INTRODUCTORY offer ") == .paidFromTrial)
    }

    @Test func aNameAppleAddsLaterIsNeverAPaidStart() {
        #expect(!SubscriptionEventTable.has("Paid Subscription from Bundle Offer"))
        #expect(SubscriptionEventKind(event: "Paid Subscription from Bundle Offer") == .other)
        #expect(SubscriptionEventKind(event: "Refund of Bundle") == .refund)
        #expect(SubscriptionEventKind(event: "Billing Retry from Bundle Offer") == .billingRetry)
    }
}
