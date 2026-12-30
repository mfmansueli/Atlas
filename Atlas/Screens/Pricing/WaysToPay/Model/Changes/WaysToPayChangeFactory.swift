//
//  WaysToPayChangeFactory.swift
//  Atlas
//

import Foundation

/// Turns what the person set in Ways to Pay into one change per way to pay,
/// with the writes Apple wants in their order.
struct WaysToPayChangeFactory {
    let appID: StoreApp.ID
    let product: PricingProduct
    let ways: WaysToPay
    var source = ChangeSource.you

    /// Its own group, so Review & Push says there what the change does to
    /// App Store Connect's prices.
    var group: String {
        String(localized: "Ways to Pay · \(product.name)", comment: "kind:section-title")
    }

    func change(_ draft: WaysToPayDraft, words: WaysToPayChangeWords, requests: [PushRequest], restoring: [PushRequest]) -> PendingChange {
        var change = PendingChange(
            id: draft.way.changeID(subscriptionID: product.id),
            appID: appID,
            section: .subscriptionPricing,
            group: group,
            groupID: product.id,
            groupNote: words.note,
            title: draft.way.title,
            oldValue: words.old,
            newValue: words.new,
            source: source,
            requests: requests,
            restoreRequests: restoring,
            conflictCheck: ConflictCheck(
                path: WaysToPayCheck.path(subscriptionID: product.id, plan: draft.way == .monthly ? .monthly : .upfront), keyPath: [], expected: nil
            )
        )
        change.waysToPay = draft
        change.creation = PendingCreation(
            id: change.id, title: PricesByCountryChanges.rowTitle(product), detail: words.detail, source: source, fields: words.fields
        )
        return change
    }

    /// The price in effect, for the check right before the push; a country's
    /// first one has none to check.
    func note(current: WaysToPayPrice?, replacing: ScheduledSubscriptionPrice?) -> SubscriptionPriceCreateRequest.PushNote {
        SubscriptionPriceCreateRequest.PushNote(replaces: replacing, current: current?.id)
    }

    /// Takes each country's later price away; undo schedules it again.
    func cancellation(
        _ draft: WaysToPayDraft, of scheduled: [String: WaysToPayPrice], plan: SubscriptionPlanType, detail: String, old: String
    ) -> PendingChange? {
        guard !scheduled.isEmpty else { return nil }
        let resources = scheduled.sorted { $0.key < $1.key }.map { $0.value.resource(subscriptionID: product.id, territoryID: $0.key, plan: plan) }
        let fields = resources.map { resource in
            PendingChangePart(
                id: resource.territoryID, title: WaysToPayText.place(resource.territoryID),
                oldValue: String(localized: "From \(WaysToPayText.shortDay(resource.startDay))", comment: "kind:label"),
                newValue: String(localized: "Canceled", comment: "kind:label"), source: source
            )
        }
        return change(
            draft,
            words: WaysToPayChangeWords(
                old: old, new: String(localized: "Today’s prices stay", comment: "kind:label"), detail: detail, fields: fields
            ),
            requests: resources.map { ScheduledPriceRemoval(price: $0).request },
            restoring: resources.map { $0.create(startsSoonestOncePassed: true).request }
        )
    }
}
