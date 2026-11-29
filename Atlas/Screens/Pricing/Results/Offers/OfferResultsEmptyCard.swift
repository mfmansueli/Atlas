//
//  OfferResultsEmptyCard.swift
//  Atlas
//

import SwiftUI

/// The trials card with nothing to read (README-DS §14): no offer or trial
/// yet, or no Sales and Trends or App Analytics to read them from.
struct OfferResultsEmptyCard: View {
    enum Kind {
        case noOffer
        case needsData
    }

    let kind: Kind

    var body: some View {
        Card {
            Text(String(localized: "Trials", comment: "kind:title"))
                .atlasTextStyle(.title3)
                .accessibilityAddTraits(.isHeader)
            switch kind {
            case .noOffer:
                EmptyStateView(
                    String(localized: "No offer to read yet", comment: "kind:empty"),
                    systemImage: "questionmark.circle",
                    text: String(localized: "Results start the day after a download first sees an offer or a free trial.", comment: "kind:empty"),
                    size: .inline
                )
            case .needsData:
                EmptyStateView(
                    String(localized: "Results need sales data", comment: "kind:empty"),
                    systemImage: "chart.line.uptrend.xyaxis",
                    text: String(localized: "Trials per download need Sales and Trends and App Analytics. Set them up in Analytics.", comment: "kind:empty"),
                    size: .inline
                )
            }
        }
        .accessibilityIdentifier(kind == .noOffer ? "pricing.offerResults.empty" : "pricing.offerResults.needsData")
    }
}
