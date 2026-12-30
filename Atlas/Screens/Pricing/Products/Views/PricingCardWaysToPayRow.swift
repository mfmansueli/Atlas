//
//  PricingCardWaysToPayRow.swift
//  Atlas
//

import SwiftUI

/// The assistant's idea for how people could pay this subscription, on its
/// card: it opens the page's Ways to Pay, where the idea is.
struct PricingCardWaysToPayRow: View {
    /// "Offer it in 173 countries"; the first when there are two.
    let title: String
    let count: Int
    let onShow: () -> Void

    var body: some View {
        HStack(spacing: Spacing.xSmall) {
            Image(systemName: "sparkle")
                .imageScale(.small)
                .foregroundStyle(Palette.ai)
                .accessibilityHidden(true)
            Text("Suggested in Ways to Pay: \(title)", comment: "kind:label · the value is the suggestion’s title")
                .atlasTextStyle(.subheadline)
                .lineLimit(1)
                .truncationMode(.tail)
            SuggestionBadge(count: count, isSmall: true)
            Spacer(minLength: Spacing.small)
            Button(String(localized: "Show", comment: "kind:button"), action: onShow)
                .plainButton()
                .accessibilityLabel(Text("Show the suggested ways to pay", comment: "kind:accessibility-label"))
                .accessibilityIdentifier("pricing.card.showWaysToPay")
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("pricing.card.waysToPay")
    }
}
