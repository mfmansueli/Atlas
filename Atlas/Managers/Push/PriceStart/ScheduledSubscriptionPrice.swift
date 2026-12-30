//
//  ScheduledSubscriptionPrice.swift
//  Atlas
//

import Foundation

/// A subscription price that starts later in one territory, as App Store
/// Connect has it: what a push needs to take it away and to put it back as
/// it was. Apple keeps one per territory, and a price that has started
/// can't be deleted.
struct ScheduledSubscriptionPrice: Codable, Hashable, Sendable {
    /// The `subscriptionPrices` resource.
    var id: String
    var subscriptionID: String
    var territoryID: String
    var pricePointID: String
    /// "2027-01-05".
    var startDay: String
    /// App Store Connect doesn't say what a scheduled price does for the
    /// people subscribed. Unless Atlas made it, they keep their price: the
    /// answer that raises nobody's.
    var preservesCurrentPrice = true
    /// Which way of paying it's for; nil is all at once, as before Atlas
    /// knew another.
    var plan: SubscriptionPlanType?
    /// Its steps for groups; nil when every seat costs the same.
    var steps: [GroupPriceStep]?

    init(
        id: String, subscriptionID: String, territoryID: String, pricePointID: String, startDay: String, preservesCurrentPrice: Bool = true,
        plan: SubscriptionPlanType = .upfront, steps: [GroupPriceStep] = []
    ) {
        self.id = id
        self.subscriptionID = subscriptionID
        self.territoryID = territoryID
        self.pricePointID = pricePointID
        self.startDay = startDay
        self.preservesCurrentPrice = preservesCurrentPrice
        self.plan = plan == .upfront ? nil : plan
        self.steps = steps.isEmpty ? nil : steps
    }

    /// The price Apple made from `create`, by its answer; nil when it has no
    /// start day or the answer names no resource.
    init?(madeFrom create: SubscriptionPriceCreateRequest, answer data: Data) {
        let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        guard let startDay = create.startDay, let id = (object?["data"] as? [String: Any])?["id"] as? String else { return nil }
        self.init(
            id: id, subscriptionID: create.subscriptionID, territoryID: create.territoryID, pricePointID: create.pricePointID,
            startDay: startDay, preservesCurrentPrice: create.data.attributes.preserveCurrentPrice, plan: create.plan, steps: create.steps
        )
    }

    /// Whether `today` is its day or later. Days are GMT's: near midnight
    /// Apple may not agree in every territory, and then refuses the delete.
    func hasStarted(on today: Date) -> Bool {
        startDay <= AnalyticsDay(today).iso
    }

    /// `DELETE /v1/subscriptionPrices/{id}`, as Apple gets it.
    var deletion: PushRequest {
        PushRequest(method: .delete, path: "\(SubscriptionPriceCreateRequest.path)/\(id)", body: nil)
    }

    /// The create that puts it back, in the place of `replaced` when another
    /// one is scheduled by then.
    func create(replacing replaced: ScheduledSubscriptionPrice? = nil, startsSoonestOncePassed: Bool = false) -> SubscriptionPriceCreateRequest {
        let hasNote = replaced != nil || startsSoonestOncePassed
        return SubscriptionPriceCreateRequest(
            subscriptionID: subscriptionID, territoryID: territoryID, pricePointID: pricePointID,
            preserveCurrentPrice: preservesCurrentPrice, startDate: startDay, plan: plan ?? .upfront, steps: steps ?? [],
            note: hasNote ? .init(replaces: replaced, startsSoonestOncePassed: startsSoonestOncePassed ? true : nil) : nil
        )
    }
}
