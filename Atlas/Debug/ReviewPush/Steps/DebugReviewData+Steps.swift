//
//  DebugReviewData+Steps.swift
//  Atlas
//

#if DEBUG
import Foundation

// Changes with several steps, for the `push-steps` scenes: a new
// subscription with a free trial, and the same trial on a subscription
// App Store Connect has.
extension DebugReviewData {
    private static let trial = NewIntroductoryOffer(mode: .freeTrial, duration: .oneWeek)

    /// Create the subscription, its group's name, texts, availability,
    /// prices in every country and the free trial.
    static var newSubscriptionWithTrial: PendingChange {
        let subscription = NewSubscription(
            group: .new(referenceName: "Lumen Plus", displayName: "Lumen Plus"),
            referenceName: "Lumen Plus Weekly",
            productID: "lumen.plus.weekly",
            period: .oneWeek,
            locale: .englishUS,
            displayName: "Lumen Plus Weekly",
            description: "Unlimited photos and reflections",
            price: Decimal(string: DebugStepsPushTransport.price)
        )
        let change = NewSubscriptionChangeBuilder(app: DebugFixtures.lumen).change(for: subscription)
        return IntroductoryOfferChangeBuilder.attaching(trial, to: change, source: .you)
    }

    static var trialEverywhere: PendingChange {
        let monthly = PricingProduct(
            id: "6450100001", name: "Lumen Plus Monthly", productID: "lumen.plus.monthly", period: .oneMonth, isInAppPurchase: false,
            reviewState: "Approved", basePrice: Decimal(string: DebugStepsPushTransport.price)
        )
        return IntroductoryOfferChangeBuilder(app: DebugFixtures.lumen).change(for: trial, subscription: monthly)
    }
}
#endif
