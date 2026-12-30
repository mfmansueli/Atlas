//
//  OfferResultsModel.swift
//  Atlas
//

import Foundation
import Observation

/// Pricing → Results' trials and offers for one app (board 101): each
/// pushed introductory offer, other offer and price change read before and
/// after it went live, what waits in Review & Push, and Restore… where the
/// number that matters got worse, which only queues the old values in
/// Review & Push (level 3: it asks first).
@MainActor
@Observable
final class OfferResultsModel {
    enum State: Equatable {
        case loading
        case loaded(OfferResultsOutcome)
        case failed(AppleErrorCopy)
    }

    let app: StoreApp
    private(set) var state = State.loading
    /// The change Restore… asks about.
    var restoreChangeID: OfferResultChange.ID?

    @ObservationIgnored private let services: any PricingServices
    @ObservationIgnored private let queue: ChangeQueue

    init(app: StoreApp, services: any PricingServices, queue: ChangeQueue) {
        self.app = app
        self.services = services
        self.queue = queue
    }

    var report: OfferResultsReport? {
        guard case let .loaded(outcome) = state else { return nil }
        return outcome.report
    }

    /// Reads the changes in `records` and the queue against what Analytics
    /// downloaded.
    func load(catalog: PricingCatalog, records: [PushRecord], today: Date) async {
        let changes = OfferResultChanges.make(
            appID: app.id, catalog: catalog, records: records,
            queued: queue.changes(for: app.id, section: .subscriptionPricing), today: today
        )
        do {
            let input = try await services.salesInput(for: app)
            state = .loaded(OfferResultsOutcome.make(changes: changes, input: input, today: today))
        } catch {
            state = .failed(AppleErrorCopy(String(localized: "Results didn’t load.", comment: "kind:error"), error: error))
        }
    }

    // MARK: - Restore

    var restoreChange: OfferResultChange? {
        restoreChangeID.flatMap { report?.change(id: $0) }
    }

    /// Whether the old values already wait in Review & Push.
    func isRestoreQueued(_ change: OfferResultChange) -> Bool {
        !change.pushed.isEmpty && change.pushed.allSatisfy { queue.change(id: $0.id)?.source == .restore }
    }

    /// Queues the old values for review. Nothing is pushed.
    func restore(_ change: OfferResultChange, at date: Date = .now) {
        for var restoring in change.pushed.compactMap({ $0.restoring(at: date) }) {
            if change.kind == .price { restoring.groupNote = PriceSchedule.groupNote(for: [restoring]) }
            queue.upsert(restoring)
        }
        restoreChangeID = nil
    }
}
