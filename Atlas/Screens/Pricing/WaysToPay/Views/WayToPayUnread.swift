//
//  WayToPayUnread.swift
//  Atlas
//

import SwiftUI

/// A way to pay that couldn't be read. It never looks like "off": it may be
/// on the App Store already.
struct WayToPayUnread: View {
    let viewModel: PricingViewModel
    let product: PricingProduct
    let copy: AppleErrorCopy

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
            ErrorCopyMessage(copy: copy)
            Spacer(minLength: Spacing.small)
            Button(String(localized: "Try Again", comment: "kind:button")) { Task { await viewModel.reloadWaysToPay(for: product) } }
                .secondaryButton()
                .accessibilityIdentifier("waysToPay.tryAgain")
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("waysToPay.unread")
    }
}
