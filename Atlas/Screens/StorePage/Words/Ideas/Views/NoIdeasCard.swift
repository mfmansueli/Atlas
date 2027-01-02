//
//  NoIdeasCard.swift
//  Atlas
//

import SwiftUI

/// Apple Ads has no words for the app in this country. The category stays
/// beside it.
struct NoIdeasCard: View {
    let appName: String
    let country: String
    let onChangeCountry: () -> Void

    var body: some View {
        Card {
            EmptyStateView(
                String(localized: "No ideas for \(appName) here", comment: "kind:title · Ideas from Apple, the app's name"),
                systemImage: "magnifyingglass",
                text: String(
                    localized: "Apple Ads has no words for this app in \(StoreCountryName.phrase(country)). Your own words still work as before.",
                    comment: "kind:empty-state · Ideas from Apple; the country, e.g. the United States"
                ),
                size: .inline
            ) {
                Button(action: onChangeCountry) {
                    Text("Try Another Country…", comment: "kind:button · Ideas from Apple")
                }
                .secondaryButton()
                .buttonBorderShape(.capsule)
                .accessibilityIdentifier("words.changeCountry")
            }
            .frame(maxWidth: .infinity)
        }
        .accessibilityIdentifier("words.ideas.none")
    }
}

#Preview {
    NoIdeasCard(appName: "Lumen", country: "US") {}
        .padding()
        .frame(width: 620)
}
