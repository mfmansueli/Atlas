//
//  CountryPriceStopNote.swift
//  Atlas
//

import SwiftUI

/// Why a country's price can't be set in Prices by Country, with the way to
/// where it can: another way to pay follows from it.
struct CountryPriceStopNote: View {
    let text: String
    let onWaysToPay: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            InlineMessage.warning(text)
                .accessibilityIdentifier("countries.popover.stop")
            Button(String(localized: "Ways to Pay", comment: "kind:button"), action: onWaysToPay)
                .secondaryButton()
                .accessibilityIdentifier("countries.popover.waysToPay")
        }
        .accessibilityElement(children: .contain)
    }
}

#Preview {
    CountryPriceStopNote(text: "Germany’s group prices change on January 15. Change both in Ways to Pay.") {}
        .padding()
        .frame(width: Metrics.payStopNoteWidth)
}
