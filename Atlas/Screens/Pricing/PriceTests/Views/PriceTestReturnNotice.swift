//
//  PriceTestReturnNotice.swift
//  Atlas
//

import SwiftUI

/// The old prices of a price test need a push: they wait in Review & Push,
/// or left it, and without them the test price stays.
struct PriceTestReturnNotice: View {
    let test: PriceTest
    let status: PriceTestReturnStatus
    /// The card's own action is the filled button.
    var isSecondary = false
    let onReview: () -> Void
    let onAdd: () -> Void

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
            InlineMessage.warning(text)
                .frame(maxWidth: .infinity, alignment: .leading)
            if isSecondary { button.secondaryButton() } else { button.primaryButton() }
        }
        .controlSize(.regular)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("priceTest.card.return")
    }

    private var button: some View {
        Button(title, action: status == .inReview ? onReview : onAdd)
            .fixedSize()
            .accessibilityIdentifier(status == .inReview ? "priceTest.card.return.review" : "priceTest.card.return.add")
    }

    private var title: String {
        status == .inReview
            ? String(localized: "Review & Push", comment: "kind:button")
            : String(localized: "Add to Review & Push", comment: "kind:button")
    }

    private var text: String {
        let day = test.endsOn.map(PriceTestText.shortDate) ?? ""
        return status == .inReview
            ? String(localized: "The old prices for \(day) wait in Review & Push. Without that push the test price stays.", comment: "kind:inline-warning")
            : String(localized: "The old prices for \(day) aren’t in Review & Push. The test price stays until you push them.", comment: "kind:inline-warning")
    }
}
