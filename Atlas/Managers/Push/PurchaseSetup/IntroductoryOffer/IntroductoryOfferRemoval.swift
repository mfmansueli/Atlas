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

    /// `GET` the offers with the dates the push compares.
    var offersPath: String {
        Self.collectionPath(subscriptionID: subscriptionID)
            + "?fields%5BsubscriptionIntroductoryOffers%5D=startDate,endDate&limit=200"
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

    /// Deletes or ends every offer the subscription has. `progress` gets
    /// (done, total) after each one and `note` each response's rate limit.
    @MainActor
    func send(
        via transport: any PushTransport,
        progress: (Int, Int) -> Void,
        note: (AppStoreConnectRateLimit?) -> Void
    ) async throws {
        let offers = try await PushPagedRead.resources(at: offersPath, via: transport, note: note).data
        let writes = offers.compactMap(write(for:))
        for (index, request) in writes.enumerated() {
            do {
                let response = try await transport.send(request)
                note(response.rateLimit)
            } catch AppStoreConnectError.notFound {
                // Deleted since the read, by an earlier try or in App Store Connect.
            }
            progress(index + 1, writes.count)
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
