//
//  TwoPathEmptyCard.swift
//  Atlas
//

import SwiftUI

/// "Too few to show rates" (board 95, a-empty): an app with a handful of
/// downloads gets no rates yet, and is told from about when it will.
struct TwoPathEmptyCard: View {
    let appName: String
    let downloads: Int

    var body: some View {
        Card {
            Text(String(localized: "Downloads by source", comment: "kind:card-title · Analytics"))
                .atlasTextStyle(.headline)
                .accessibilityAddTraits(.isHeader)
            EmptyStateView(
                String(localized: "Too few to show rates", comment: "kind:empty-title · Analytics two paths"),
                systemImage: "chart.bar",
                text: TwoPathState.tooFewText(appName: appName, downloads: downloads),
                size: .inline
            )
            .frame(maxWidth: .infinity)
        }
        .accessibilityIdentifier("analytics.twoPath.empty")
    }
}
