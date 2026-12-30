//
//  CampaignLinkSuggestionLine.swift
//  Atlas
//

import SwiftUI

/// A link an assistant suggests, at the top of Analytics → Links: what for,
/// why, Dismiss and Make Link…, which opens New Link with everything
/// filled in.
struct CampaignLinkSuggestionLine: View {
    let suggestion: CampaignLinkSuggestion
    /// "Lumen’s page", for a suggestion without a product page.
    let defaultPage: String
    let onDismiss: () -> Void
    let onMake: () -> Void

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
            Image(systemName: "sparkle")
                .imageScale(.small)
                .foregroundStyle(Palette.ai)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                HStack(alignment: .firstTextBaseline, spacing: Spacing.xSmall) {
                    Text(title)
                        .atlasTextStyle(.headline)
                        .lineLimit(2)
                    if let confidence = suggestion.layers?.confidence { HowSureMeter(confidence: confidence) }
                }
                Text(suggestion.why)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .lineLimit(3)
                    .accessibilityIdentifier("analytics.links.suggestion.why")
                if let details = suggestion.layers?.details { SuggestionDetailsDisclosure(details: details) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button(String(localized: "Dismiss", comment: "kind:button"), action: onDismiss)
                .accessibilityIdentifier("analytics.links.suggestion.dismiss")
            Button(String(localized: "Make Link…", comment: "kind:button · Analytics, Links: opens New Link with a suggestion filled in"), action: onMake)
                .rowActionButton()
                .accessibilityIdentifier("analytics.links.suggestion.make")
        }
        .controlSize(.regular)
        .padding(Spacing.medium)
        .background(Palette.aiSurface, in: RoundedRectangle(cornerRadius: Radius.banner, style: .continuous))
        .aiArrived(key: suggestion.id.uuidString, arrivedAt: suggestion.receivedAt)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(title))
        .accessibilityIdentifier("analytics.links.suggestion")
    }

    /// "Claude Code suggests “Podcast”, to Private diary."
    private var title: String {
        let page = suggestion.page?.name ?? defaultPage
        return String(
            localized: "\(suggestion.client.asSubject) suggests a link: “\(suggestion.name)”, to \(page).",
            comment: "kind:label · Analytics, Links: the assistant, the link's name and the page it opens"
        )
    }
}
