//
//  PriceChangeProposal.swift
//  Atlas
//

import Foundation

/// One price waiting in Review & Push, as a preview asks App Store Connect
/// about it: the country's price point and the day it would start.
struct PriceChangeProposal: Hashable, Sendable {
    var subscriptionID: String
    var territoryID: String
    var pricePointID: String
    /// "2026-12-30".
    var startDay: String
    /// The steps for groups that go with it.
    var steps: [GroupPriceStep] = []

    /// The price a change sets; nil for one that sets none, can't be pushed
    /// or belongs to a subscription App Store Connect doesn't have yet. A
    /// change without a day starts tomorrow, the first day Apple takes.
    init?(change: PendingChange, today: Date) {
        guard change.isPriceChange, change.blockedReason == nil,
              let create = change.requests.lazy.compactMap(SubscriptionPriceCreateRequest.init).first,
              QueuedSubscriptionPlaceholder(token: create.subscriptionID) == nil
        else { return nil }
        let tomorrow = AnalyticsDay(today).adding(1).iso
        subscriptionID = create.subscriptionID
        territoryID = create.territoryID
        pricePointID = create.pricePointID
        // The days compare as text: "2026-12-30".
        startDay = create.startDay.flatMap { PriceSchedule.date(ofDay: $0) == nil ? nil : max($0, tomorrow) } ?? tomorrow
        steps = create.steps
    }

    init(subscriptionID: String, territoryID: String, pricePointID: String, startDay: String) {
        self.subscriptionID = subscriptionID
        self.territoryID = territoryID
        self.pricePointID = pricePointID
        self.startDay = startDay
    }

    /// The prices of a review group that Apple can be asked about.
    static func proposals(in changes: [PendingChange], today: Date) -> [PriceChangeProposal] {
        changes.compactMap { PriceChangeProposal(change: $0, today: today) }
    }
}
