//
//  OfferSalesBanner.swift
//  Atlas
//

import SwiftUI

/// A key whose role can't read sales (AppleErrorCopy, 403): "This key
/// can’t read sales. Use a key with Admin, Finance or Sales access.",
/// Details with what App Store Connect answered, Fix a Problem and Open
/// Settings.
struct OfferSalesBanner: View {
    let copy: AppleErrorCopy
    @State private var showsDetails = false

    var body: some View {
        Banner(
            kind: .apiError, title: OfferResultsOutcome.cantReadSalesTitle, message: OfferResultsOutcome.cantReadSalesMessage,
            isInline: true, fixTopic: copy.fixTopic
        ) {
            if let details = copy.details {
                Button(String(localized: "Details", comment: "kind:button")) { showsDetails.toggle() }
                    .popover(isPresented: $showsDetails, arrowEdge: .bottom) {
                        Text(details)
                            .atlasTextStyle(.callout)
                            .foregroundStyle(Palette.label2)
                            .textSelection(.enabled)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(Spacing.medium)
                    }
                    .accessibilityIdentifier("pricing.offerResults.details")
            }
            SettingsLink {
                Text(String(localized: "Open Settings", comment: "kind:button"))
            }
            .accessibilityIdentifier("pricing.offerResults.openSettings")
        }
        .accessibilityIdentifier("pricing.offerResults.cantReadSales")
    }
}
