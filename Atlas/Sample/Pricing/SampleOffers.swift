//
//  SampleOffers.swift
//  Atlas
//

import Foundation

/// Lumen Plus's offers in the Sample App: the boards' own, with a code that
/// names no year and ends after today, and Monthly's free week, since
/// Analytics counts trials of both subscriptions. Apple's reports name them
/// the same way.
enum SampleOffers {
    /// The offer code customers type.
    static let code = "PRESS"

    static var annual: [SubscriptionOffer] {
        PricingSampleData.offers.map { offer in
            guard offer.kind == .offerCode else { return offer }
            let end = SampleStage.date(SampleStage.boardDay.addingTimeInterval(45 * 86400), writtenOn: SampleStage.boardDay)
            var offer = offer
            offer.name = "\(code) · 1 month free"
            offer.eligibility = "500 one-time codes · expires \(SampleStage.dayText(end))"
            return offer
        }
    }

    static var monthly: [SubscriptionOffer] {
        annual.filter { $0.kind == .introductory }.map { offer in
            var offer = offer
            offer.eligibility = "New subscribers · Monthly"
            offer.rule = "Free for 1 week, then the territory’s Monthly price"
            return offer
        }
    }

    static func name(_ kind: OfferKind) -> String {
        kind == .offerCode ? code : annual.first { $0.kind == kind }?.name ?? ""
    }
}
