//
//  SubscriptionPriceOutcome.swift
//  Atlas
//

import Foundation

/// What a pushed change set: the prices Apple scheduled for it, by
/// territory. The change keeps the day they start, and its undo takes them
/// away again: Apple has room for one scheduled price per territory, so
/// sending the old one as well would be refused.
struct SubscriptionPriceOutcome {
    var made: [String: ScheduledSubscriptionPrice]

    func applied(to change: PendingChange) -> PendingChange {
        var change = change
        let sent = change.requests.compactMap(SubscriptionPriceCreateRequest.init)
        change.requests = change.requests.map { request in
            // One it was to take away had started: the price that went instead.
            let sent = SubscriptionPriceCreateRequest(request) ?? ScheduledPriceRemoval(request)?.whenStarted
            guard let sent, let made = made[sent.territoryID] else { return request }
            var dated = sent.starting(on: made.startDay)
            // Should it go again after an undo, its day may have passed.
            dated.atlas = .init(replaces: sent.atlas?.replaces, startsSoonestOncePassed: true, steps: sent.atlas?.steps)
            return dated.request
        }
        change.restoreRequests = change.restoreRequests.map { request in
            guard let old = SubscriptionPriceCreateRequest(request), let made = made[old.territoryID] else { return request }
            // It took a scheduled price's place: that one comes back.
            if let replaced = sent.first(where: { $0.territoryID == old.territoryID })?.atlas?.replaces {
                return replaced.create(replacing: made, startsSoonestOncePassed: true).request
            }
            return ScheduledPriceRemoval(price: made, whenStarted: old).request
        }
        change.restoreRequests += firstMonthlyPrices(of: change)
        if change.groupNote != nil, change.isPriceChange, let schedule = PriceSchedule(change: change) {
            change.groupNote = schedule.note(for: [change])
        }
        return change
    }

    /// The monthly prices made where there was none: an undo stops offering
    /// them and has no old price to put back, so what hasn't started goes.
    private func firstMonthlyPrices(of change: PendingChange) -> [PushRequest] {
        guard !change.restoreRequests.isEmpty else { return [] }
        let covered = Set(change.restoreRequests.compactMap {
            SubscriptionPriceCreateRequest($0)?.territoryID ?? ScheduledPriceRemoval($0)?.price.territoryID
        })
        return made.values
            .filter { $0.plan == .monthly && !covered.contains($0.territoryID) }
            .sorted { $0.territoryID < $1.territoryID }
            .map { ScheduledPriceRemoval(price: $0, staysOnceStarted: true).request }
    }
}
