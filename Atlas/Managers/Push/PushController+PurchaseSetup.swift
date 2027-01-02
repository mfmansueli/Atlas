//
//  PushController+PurchaseSetup.swift
//  Atlas
//

import Foundation

// A plan's level in its subscription group, a new in-app purchase's steps, a new subscription's or in-app purchase's
// availability everywhere, a subscription's introductory offer (and its
// old one deleted or ended), a promotional offer, win-back offer or offer
// code with its prices, an offer code's custom code or one-time codes
// (never made twice), and a product's App Review screenshot: each is one
// queued request the push turns into the reads and writes it needs.
extension PushController {
    /// Every territory App Store Connect has, read on first use in a push.
    func everyTerritory(transport: any PushTransport) async throws -> [String] {
        try await subscriptionSetup.everyTerritory(via: transport) { noteRequest($0) }
    }

    /// Sends `request` when it's one of these steps; false for any other.
    func sendPurchaseSetupStep(_ request: PushRequest, at index: Int, transport: any PushTransport) async throws -> Bool {
        if try await sendAvailabilityStep(request, transport: transport) { return true }
        if let level = SubscriptionLevelWrite(request) {
            try await level.send(via: transport) { noteRequest($0) }
            return true
        }
        if let create = NewInAppPurchaseCreate(request) {
            let id = try await create.send(via: transport) { noteRequest($0) }
            update(index) { item in
                item.createdID = id
                item.createdIDs[NewInAppPurchaseChangeBuilder.type] = id
            }
            return true
        }
        if let price = InAppPurchaseStartingPrice(request) {
            try await price.send(via: transport) { noteRequest($0) }
            return true
        }
        if try await sendIntroductoryOfferStep(request, at: index, transport: transport) { return true }
        if let write = SubscriptionOfferWrite(request) {
            let id = try await write.send(via: transport) { noteRequest($0) }
            update(index) { item in
                item.createdID = id
                item.createdIDs[write.resource.type] = id
            }
            return true
        }
        if let codes = OfferCodeCodesCreate(request) {
            let id = try await codes.send(via: transport, before: items[index].oneTimeBatchesBefore[codes.offerCodeID]) { before in
                update(index) { $0.oneTimeBatchesBefore[codes.offerCodeID] = before }
            } note: { rateLimit in
                noteRequest(rateLimit)
            }
            if let id {
                update(index) { item in
                    item.createdID = id
                    item.createdIDs[codes.type] = id
                }
            }
            return true
        }
        if try await sendInAppPurchaseOfferCodeStep(request, at: index, transport: transport) { return true }
        guard let screenshot = PurchaseReviewScreenshotPush(request) else { return false }
        defer { update(index) { $0.progressNote = nil } }
        try await screenshot.send(
            via: transport,
            note: { noteRequest($0) },
            progress: { note in update(index) { $0.progressNote = note } }
        )
        return true
    }

    /// Where something is offered: a subscription, its monthly payments or
    /// an in-app purchase; false for any other request.
    private func sendAvailabilityStep(_ request: PushRequest, transport: any PushTransport) async throws -> Bool {
        if let availability = MonthlyPlanAvailability(request) {
            try await availability.send(via: transport) { noteRequest($0) }
            return true
        }
        if let availability = SubscriptionAvailabilityEverywhere(request) {
            let territories = try await everyTerritory(transport: transport)
            try await availability.send(territoryIDs: territories, via: transport) { noteRequest($0) }
            return true
        }
        guard let availability = InAppPurchaseAvailabilityEverywhere(request) else { return false }
        let territories = try await everyTerritory(transport: transport)
        let response = try await transport.send(availability.request(territoryIDs: territories))
        noteRequest(response.rateLimit)
        return true
    }

    /// A subscription's introductory offer, or its old one deleted or
    /// ended; false for any other request.
    private func sendIntroductoryOfferStep(_ request: PushRequest, at index: Int, transport: any PushTransport) async throws -> Bool {
        let step = items[index].sentRequestCount
        if let removal = IntroductoryOfferRemoval(request) {
            defer { update(index) { $0.progressNote = nil } }
            try await removal.send(via: transport, slots: slots) { event in
                noteParts(event, of: .countries, step: step, at: index)
            } note: { rateLimit in
                noteRequest(rateLimit)
            }
            return true
        }
        guard let offer = IntroductoryOfferEverywhere(request) else { return false }
        defer { update(index) { $0.progressNote = nil } }
        try await subscriptionSetup.send(offer, via: transport) { event in
            noteParts(event, of: .countries, step: step, at: index)
        } note: { rateLimit in
            noteRequest(rateLimit)
        }
        return true
    }
}
