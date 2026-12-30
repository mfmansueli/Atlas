//
//  SubscriptionPriceCreateRequest.swift
//  Atlas
//

import Foundation

/// The body of `POST /v1/subscriptionPrices`: one territory's new price
/// point for a subscription. Without a `startDate` it's the first price,
/// refused once the subscription is approved (`PushController+PriceStart`).
/// `preserveCurrentPrice` keeps existing subscribers on what they pay today.
/// It names the plan: paid all at once, or a year paid monthly, whose prices
/// are its own.
struct SubscriptionPriceCreateRequest: Codable, Hashable, Sendable {
    var data: Payload
    /// The steps for groups, which Apple takes with the price they belong to.
    var included: [IncludedStep]?
    /// What only the push reads. Apple never gets it (`asSent`).
    var atlas: PushNote?

    struct Payload: Codable, Hashable, Sendable {
        var type = "subscriptionPrices"
        var attributes: Attributes
        var relationships: Relationships
    }

    struct Attributes: Codable, Hashable, Sendable {
        var preserveCurrentPrice: Bool
        var startDate: String?
        /// Nil only in a change queued before Atlas sent it.
        var planType: SubscriptionPlanType?
    }

    struct Relationships: Codable, Hashable, Sendable {
        var subscription: Link
        var territory: Link
        var subscriptionPricePoint: Link
        /// Names what's in `included`; nil for a price without steps.
        var additionalPriceTiers: Links?
    }

    struct Link: Codable, Hashable, Sendable {
        var data: PricingAPIIdentifier
    }

    struct Links: Codable, Hashable, Sendable {
        var data: [PricingAPIIdentifier]
    }

    /// One step, made with the price: "${step-10}" is its ID until Apple
    /// gives it one.
    struct IncludedStep: Codable, Hashable, Sendable {
        var type = SubscriptionPriceCreateRequest.stepType
        var id: String
        var attributes: StepAttributes
        var relationships: StepRelationships
    }

    struct StepAttributes: Codable, Hashable, Sendable {
        var minQuantity: Int
    }

    struct StepRelationships: Codable, Hashable, Sendable {
        var subscriptionPricePoint: Link
    }

    struct PushNote: Codable, Hashable, Sendable {
        /// The price the territory has scheduled, which this one takes the
        /// place of. Apple keeps one per territory, so the push deletes it
        /// first and puts it back when Apple refuses the new one.
        var replaces: ScheduledSubscriptionPrice?
        /// It goes as soon as Apple allows when its `startDate` has passed:
        /// an undo, or a price test's old prices.
        var startsSoonestOncePassed: Bool?
        /// The price in effect when the change was made: another one there
        /// means it changed in App Store Connect meanwhile. Only Ways to Pay
        /// sets it.
        var current: String?
        /// What the schedule says about keeping people's price, where the
        /// price goes down with steps for groups: Apple lets nobody keep
        /// theirs there, whatever it says.
        var schedulePreserves: Bool?
        /// What each step costs, to schedule them again and to show them.
        var steps: [GroupPriceStep]?
    }

    init(
        subscriptionID: String,
        territoryID: String,
        pricePointID: String,
        preserveCurrentPrice: Bool = true,
        startDate: String? = nil,
        plan: SubscriptionPlanType = .upfront,
        steps: [GroupPriceStep] = [],
        note: PushNote? = nil
    ) {
        data = Payload(
            attributes: Attributes(preserveCurrentPrice: preserveCurrentPrice, startDate: startDate, planType: plan),
            relationships: Relationships(
                subscription: Link(data: PricingAPIIdentifier(type: "subscriptions", id: subscriptionID)),
                territory: Link(data: PricingAPIIdentifier(type: "territories", id: territoryID)),
                subscriptionPricePoint: Link(data: PricingAPIIdentifier(type: "subscriptionPricePoints", id: pricePointID)),
                additionalPriceTiers: steps.isEmpty ? nil : Links(data: steps.map(Self.identifier))
            )
        )
        included = steps.isEmpty ? nil : steps.map { step in
            IncludedStep(
                id: Self.identifier(step).id,
                attributes: .init(minQuantity: step.fromSeats),
                relationships: .init(subscriptionPricePoint: Link(data: PricingAPIIdentifier(type: "subscriptionPricePoints", id: step.pricePointID)))
            )
        }
        atlas = note
        if !steps.isEmpty {
            atlas = note ?? PushNote()
            atlas?.steps = steps
        }
    }

    static let path = "/v1/subscriptionPrices"
    static let stepType = "subscriptionPriceTiers"

    private static func identifier(_ step: GroupPriceStep) -> PricingAPIIdentifier {
        PricingAPIIdentifier(type: stepType, id: "${step-\(step.fromSeats)}")
    }

    /// The price a request creates; nil for any other request.
    init?(_ request: PushRequest) {
        guard request.method == .post, request.path == Self.path, let body = request.body,
              let decoded = try? JSONDecoder().decode(Self.self, from: body)
        else { return nil }
        self = decoded
    }

    /// The queued request, with what only the push reads.
    var request: PushRequest {
        (try? PushRequest.json(.post, Self.path, self)) ?? PushRequest(method: .post, path: Self.path)
    }

    /// The same price as Apple gets it.
    var asSent: SubscriptionPriceCreateRequest {
        var sent = self
        sent.atlas = nil
        return sent
    }

    var pricePointID: String { data.relationships.subscriptionPricePoint.data.id }
    var subscriptionID: String { data.relationships.subscription.data.id }
    var territoryID: String { data.relationships.territory.data.id }
    var startDay: String? { data.attributes.startDate }
    /// Nil only in a change queued before Atlas sent it: paid all at once.
    var plan: SubscriptionPlanType { data.attributes.planType ?? .upfront }
    var steps: [GroupPriceStep] { atlas?.steps ?? [] }

    /// The same price, starting on `day` ("2026-12-30"); nil is as soon as
    /// Apple allows.
    func starting(on day: String?) -> SubscriptionPriceCreateRequest {
        var dated = self
        dated.data.attributes.startDate = day
        return dated
    }
}
