//
//  PriceScheduleWrite.swift
//  Atlas
//

import Foundation

/// A queued change of the app's or an in-app purchase's prices
/// (`PriceScheduleOwner`). App Store Connect replaces the whole schedule, so
/// the push reads the one it has now, every page, puts only this change in
/// it (`ManualPriceChange`) and sends that: no country loses a price set
/// since. When it isn't what the change was made from, nothing is sent.
struct PriceScheduleWrite: Sendable {
    let owner: PriceScheduleOwner
    let change: ManualPriceChange

    /// Nil for a schedule without Atlas's note: a new in-app purchase's
    /// first price (`InAppPurchaseStartingPrice`).
    init?(_ request: PushRequest) {
        guard request.method == .post, [PriceScheduleOwner.appPath, PriceScheduleOwner.inAppPurchasePath].contains(request.path),
              let body = PushPagedRead.body(of: request), let note = body[PriceScheduleOwner.noteKey],
              let data = try? JSONSerialization.data(withJSONObject: note),
              let change = try? JSONDecoder().decode(ManualPriceChange.self, from: data),
              let resource = body["data"] as? [String: Any]
        else { return nil }
        if let id = PushPagedRead.relationshipID("app", of: resource) {
            owner = .app(id)
        } else if let id = PushPagedRead.relationshipID("inAppPurchase", of: resource) {
            owner = .inAppPurchase(id)
        } else {
            return nil
        }
        self.change = change
    }

    @MainActor
    func send(via transport: any PushTransport, today: Date, note: (AppStoreConnectRateLimit?) -> Void) async throws {
        let day = AnalyticsDay(today).iso
        let now = try await schedule(via: transport, today: day, note: note)
        let request = try owner.request(change.applied(to: now, today: day))
        do {
            try await note(transport.send(request).rateLimit)
        } catch let error as AppStoreConnectError {
            guard case .app = owner else { throw error }
            throw AppPriceAvailabilityRefusal(kind: .price, error: error) ?? error
        }
    }

    /// The schedule App Store Connect has; nil when there's no price yet.
    @MainActor
    private func schedule(
        via transport: any PushTransport, today: String, note: (AppStoreConnectRateLimit?) -> Void
    ) async throws -> ManualPriceSchedule? {
        let response: AppStoreConnectResponse
        do {
            response = try await transport.fetch(owner.schedulePath)
        } catch AppStoreConnectError.notFound {
            return nil
        }
        note(response.rateLimit)
        let object = try? JSONSerialization.jsonObject(with: response.data) as? [String: Any]
        guard let resource = object?["data"] as? [String: Any], let id = resource["id"] as? String else { return nil }
        guard let base = PushPagedRead.relationshipID("baseTerritory", of: resource) else { throw PriceScheduleStop.unreadable }
        let read = try await PushPagedRead.resources(at: owner.manualPricesPath(scheduleID: id), via: transport, note: note)
        guard let prices = owner.manualPrices(in: read.data) else { throw PriceScheduleStop.unreadable }
        return ManualPriceSchedule(baseTerritoryID: base, prices: prices, today: today)
    }
}
