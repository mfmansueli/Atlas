//
//  WayToPayQueuedActions.swift
//  Atlas
//

import SwiftUI

/// What a card offers while its change waits in Review & Push: Edit… for
/// prices, which stay to edit until the push, and Undo for a change that
/// takes something away.
struct WayToPayQueuedActions: View {
    let viewModel: PricingViewModel
    let product: PricingProduct
    let way: WayToPay
    let change: PendingChange

    var body: some View {
        if change.waysToPay?.monthly != nil || change.waysToPay?.groups != nil {
            WayToPayEditButton(way: way) { Task { await viewModel.editWay(way, product: product) } }
        } else {
            Button(String(localized: "Undo", comment: "kind:button")) { viewModel.undoWay(way, product: product) }
                .secondaryButton()
                .accessibilityIdentifier("waysToPay.\(way.rawValue).undo")
        }
    }
}
