//
//  IntroductoryOfferRemoval.swift
//  Atlas
//

import Foundation

/// Deletes or ends a subscription's introductory offer in every territory
/// that has one. App Store Connect keeps one `subscriptionIntroductoryOffers`
/// resource per territory and lets you change only an offer's end date
/// (`PATCH /v1/subscriptionIntroductoryOffers/{id}`), so changing the terms
/// deletes the old offer (`DELETE …/{id}`) before the new one is created.
///
/// The queued request is `DELETE /v1/subscriptions/{id}/introductoryOffers`
/// to delete every offer, or `PATCH` on that path with `atlas.endDate` to
/// end them that day. Apple has no such endpoint, so nothing else reads it
/// as one of its own. The push reads the offers the subscription has when
/// it runs. An offer that's already gone, or already ends that day, is
/// skipped, so a retry picks up where it stopped. One that wouldn't start
/// before the end date is deleted.
struct IntroductoryOfferRemoval: Hashable, Sendable {
    enum Action: Hashable, Sendable {
        case delete
        /// The last day new subscribers get it.
        case end(Date)
    }

    var subscriptionID: String
    var action: Action

    static let metaKey = "atlas"
    static let endDateKey = "endDate"

    init(subscriptionID: String, action: Action) {
        self.subscriptionID = subscriptionID
        self.action = action
    }

    /// The step a queued change carries; nil for any other request.
    init?(_ request: PushRequest) {
        let parts = request.path.split(separator: "/")
        guard parts.count == 4, parts[0] == "v1", parts[1] == "subscriptions", parts[3] == "introductoryOffers" else { return nil }
        switch request.method {
        case .delete:
            action = .delete
        case .patch:
            let meta = PushPagedRead.body(of: request)?[Self.metaKey] as? [String: Any]
            guard let day = (meta?[Self.endDateKey] as? String).flatMap(NewIntroductoryOffer.day(from:)) else { return nil }
            action = .end(day)
        default:
            return nil
        }
        subscriptionID = String(parts[2])
    }

    /// The queued request.
    var request: PushRequest {
        let path = Self.collectionPath(subscriptionID: subscriptionID)
        switch action {
        case .delete:
            return PushRequest(method: .delete, path: path, body: nil)
        case let .end(day):
            return PushPagedRead.request(.patch, path, [Self.metaKey: [Self.endDateKey: NewIntroductoryOffer.dayString(day)]])
        }
    }

    static func collectionPath(subscriptionID: String) -> String {
        "/v1/subscriptions/\(subscriptionID)/introductoryOffers"
    }

    /// `GET` the offers with their territory and the dates the push compares.
    var offersPath: String {
        Self.collectionPath(subscriptionID: subscriptionID)
            + "?include=territory&fields%5BsubscriptionIntroductoryOffers%5D=startDate,endDate,territory"
            + "&fields%5Bterritories%5D=currency&limit=200"
    }

    static func offerPath(_ id: String) -> String {
        "\(IntroductoryOfferEverywhere.path)/\(id)"
    }

    /// One offer's `PATCH` with its new end date, as Apple gets it.
    static func endRequest(offerID: String, on day: Date) -> PushRequest {
        PushPagedRead.request(.patch, offerPath(offerID), [
            "data": ["type": "subscriptionIntroductoryOffers", "id": offerID, "attributes": ["endDate": NewIntroductoryOffer.dayString(day)]],
        ])
    }

    // MARK: - Sending

    /// What the writes of every subscription of a push share (`PushSlots`).
    static let slotKey = "subscriptionIntroductoryOfferRemovals"

    /// One country's writes: it may have a scheduled offer beside today's.
    private struct CountryWrites: Hashable, Sendable {
        var country: String
        var requests: [PushRequest]
    }

    /// Deletes or ends every offer the subscription has, a few countries at
    /// once. Apple has no request for several. The first one refused stops
    /// the rest, so a replaced offer never leaves more countries without one
    /// than it has to. `report` hears of each country and `note` of each
    /// response's rate limit.
    @MainActor
    func send(
        via transport: any PushTransport,
        slots: PushSlots,
        report: (PushStepPartsEvent) -> Void,
        note: (AppStoreConnectRateLimit?) -> Void
    ) async throws {
        let offers = try await PushPagedRead.resources(at: offersPath, via: transport, note: note).data
        var countries: [String] = []
        var writes: [String: [PushRequest]] = [:]
        for offer in offers {
            guard let id = offer["id"] as? String else { continue }
            let country = PushPagedRead.relationshipID("territory", of: offer) ?? id
            if !countries.contains(country) { countries.append(country) }
            if let request = write(for: offer) { writes[country, default: []].append(request) }
        }
        report(.listed(countries, done: Set(countries.filter { writes[$0] == nil })))
        let left = countries.compactMap { country in writes[country].map { CountryWrites(country: country, requests: $0) } }
        try await slots.forEach(left, key: Self.slotKey) { item in
            var limits: [AppStoreConnectRateLimit?] = []
            for request in item.requests {
                do {
                    try await limits.append(transport.send(request).rateLimit)
                } catch AppStoreConnectError.notFound {
                    // Deleted since the read, by an earlier try or in App Store Connect.
                }
            }
            return limits
        } finished: { item, limits in
            limits.forEach(note)
            report(.changed([item.country], .done))
        } starting: { item in
            report(.changed([item.country], .sending))
        } failed: { item, error in
            report(.changed([item.country], PushProgressState(partError: error)))
        }
    }

    /// What one offer needs; nil when it's done already.
    private func write(for offer: [String: Any]) -> PushRequest? {
        guard let id = offer["id"] as? String else { return nil }
        switch action {
        case .delete:
            return PushRequest(method: .delete, path: Self.offerPath(id), body: nil)
        case let .end(day):
            let attributes = offer["attributes"] as? [String: Any] ?? [:]
            let end = NewIntroductoryOffer.dayString(day)
            // App Store Connect's dates are yyyy-MM-dd, so they compare as text.
            if let start = attributes["startDate"] as? String, start > end {
                return PushRequest(method: .delete, path: Self.offerPath(id), body: nil)
            }
            if let current = attributes["endDate"] as? String, current <= end { return nil }
            return Self.endRequest(offerID: id, on: day)
        }
    }
}
