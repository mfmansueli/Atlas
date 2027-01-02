//
//  PageTestSuggestionCard.swift
//  Atlas
//

import SwiftUI

/// An assistant's suggestion for the page test: what, why, and the button
/// that goes on with it. Using a version or stopping still asks first.
struct PageTestSuggestionCard: View {
    let suggestion: PageTestSuggestion
    let onUse: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        WrappingRow(spacing: Spacing.medium) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
                Image(systemName: "sparkle")
                    .imageScale(.small)
                    .foregroundStyle(Palette.ai)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                    HStack(alignment: .firstTextBaseline, spacing: Spacing.xSmall) {
                        Text(suggestion.title)
                            .atlasTextStyle(.headline)
                        if let confidence = suggestion.layers?.confidence { HowSureMeter(confidence: confidence) }
                    }
                    Text(suggestion.why)
                        .atlasTextStyle(.callout)
                        .foregroundStyle(Palette.label2)
                        .accessibilityIdentifier("pageTest.suggestion.why")
                    if let details = suggestion.layers?.details { SuggestionDetailsDisclosure(details: details) }
                }
            }
            .growsInRow(minWidth: Metrics.pageTestTextMinWidth)
            HStack(spacing: Spacing.small) {
                Button(suggestion.buttonTitle, action: onUse)
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("pageTest.suggestion.use")
                Button(String(localized: "Dismiss", comment: "kind:button"), action: onDismiss)
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("pageTest.suggestion.dismiss")
            }
        }
        .padding(Spacing.medium)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.aiSurface, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .aiArrived(key: suggestion.id, arrivedAt: suggestion.receivedAt)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(suggestion.title))
        .accessibilityIdentifier("pageTest.suggestion")
    }
}
