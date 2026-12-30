//
//  ProviderNumberCard.swift
//  Atlas
//

import SwiftUI

/// "First, your provider number": three steps and one field, shown once
/// for the account. Apple's API doesn't have the number, so it comes from
/// a link made in App Store Connect.
struct ProviderNumberCard: View {
    let links: CampaignLinksModel
    var onSaved: () -> Void = {}

    @State private var text = ""
    @Environment(\.openURL) private var openURL

    init(links: CampaignLinksModel, text: String = "", onSaved: @escaping () -> Void = {}) {
        self.links = links
        self.onSaved = onSaved
        _text = State(initialValue: text)
    }

    var body: some View {
        let reading = links.reading(text)
        Card {
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                Text("First, your provider number", comment: "kind:title · Analytics, Links")
                    .atlasTextStyle(.title3)
                    .accessibilityAddTraits(.isHeader)
                Text("It tells Apple the downloads are yours. You paste it once, for all your apps.", comment: "kind:description · Analytics, Links")
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .lineLimit(3)
            }
            VStack(alignment: .leading, spacing: Spacing.small) {
                ForEach(Array(Self.steps(appName: links.app.name).enumerated()), id: \.offset) { index, step in
                    ProviderNumberStep(number: index + 1, text: step)
                }
            }
            .padding(.vertical, Spacing.xxSmall)
            ProviderNumberField(text: $text, reading: reading, accountName: links.account?.name) { save(reading) }
            Divider()
                .padding(.top, Spacing.xxSmall)
            footer(reading)
        }
        .accessibilityIdentifier("analytics.links.provider")
    }

    private func footer(_ reading: ProviderNumberReading) -> some View {
        HStack(alignment: .center, spacing: Spacing.small) {
            Text("Campaigns shows up there about a day after the first downloads.", comment: "kind:hint · Analytics, Links, provider number")
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
                .lineLimit(3)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(String(localized: "Open App Store Connect", comment: "kind:button")) {
                openURL(AppStoreConnectWebPage.analytics(appID: links.app.id))
            }
            .secondaryButton()
            .accessibilityIdentifier("analytics.links.provider.open")
            Button(String(localized: "Save Number", comment: "kind:button · Analytics, Links, provider number")) { save(reading) }
                .primaryButton()
                .disabled(reading.number == nil || links.account == nil)
                .accessibilityIdentifier("analytics.links.provider.save")
        }
    }

    private func save(_ reading: ProviderNumberReading) {
        guard let number = reading.number, links.account != nil else { return }
        links.saveProviderNumber(number)
        onSaved()
    }

    static func steps(appName: String) -> [String] {
        [
            String(localized: "In App Store Connect, open \(appName) → Analytics → Campaigns.", comment: "kind:step · Analytics, Links, provider number"),
            String(localized: "Click + and make any link.", comment: "kind:step · Analytics, Links, provider number"),
            String(localized: "Paste that link here. Atlas finds the number in it.", comment: "kind:step · Analytics, Links, provider number"),
        ]
    }
}
