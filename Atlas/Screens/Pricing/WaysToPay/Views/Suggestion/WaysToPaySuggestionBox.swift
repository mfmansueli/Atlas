//
//  WaysToPaySuggestionBox.swift
//  Atlas
//

import SwiftUI

/// The assistant's idea for a way to pay, inside the card it's about
/// (README-DS §26): what to do, why, now and suggested, then Show Prices,
/// Dismiss and Accept.
struct WaysToPaySuggestionBox: View {
    let viewModel: PricingViewModel
    let product: PricingProduct
    let suggestion: WaysToPaySuggestion

    @State private var isSettling = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            Text(suggestion.title)
                .atlasTextStyle(.headline)
                .fixedSize(horizontal: false, vertical: true)
            box
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("\(identifier).suggestion")
    }

    private var identifier: String { "waysToPay.\(suggestion.way.rawValue)" }
    private var isAccepting: Bool { viewModel.waysToPay.accepting.contains(suggestion.id) }

    private var box: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
                Pill(text: String(localized: "Suggested", comment: "kind:pill"), style: .machineTranslated)
                    .fixedSize()
                Text(suggestion.source)
                    .foregroundStyle(Palette.label2)
                    .fixedSize()
                Text(suggestion.why)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityIdentifier("\(identifier).suggestion.why")
                if let confidence = suggestion.layers?.confidence { HowSureMeter(confidence: confidence) }
            }
            Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: Spacing.large, verticalSpacing: Spacing.xxSmall) {
                GridRow {
                    heading(String(localized: "Now"), color: Palette.label2)
                    Text(now)
                        .foregroundStyle(Palette.label2)
                }
                .accessibilityElement(children: .combine)
                GridRow {
                    heading(String(localized: "Suggested"), color: Palette.ai)
                    Text(suggestion.valueText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
            }
            buttons
            if let details = suggestion.layers?.details { SuggestionDetailsDisclosure(details: details) }
        }
        .atlasTextStyle(.callout)
        .padding(.horizontal, Spacing.medium)
        .padding(.vertical, Spacing.small)
        .frame(maxWidth: .infinity, alignment: .leading)
        .suggestionSurface(isSettling: isSettling, arrivalKey: suggestion.id, arrivedAt: suggestion.receivedAt)
    }

    private func heading(_ text: String, color: Color) -> some View {
        Text(text)
            .atlasTextStyle(.subheadline)
            .fontWeight(.semibold)
            .textCase(.uppercase)
            .foregroundStyle(color)
    }

    private var buttons: some View {
        HStack(spacing: Spacing.small) {
            if isAccepting {
                ProgressView()
                    .controlSize(.small)
                Text("Working out every country’s price", comment: "kind:progress")
                    .foregroundStyle(Palette.label2)
            }
            Spacer(minLength: 0)
            Button(String(localized: "Show Prices", comment: "kind:button")) {
                Task { await viewModel.showWaysToPaySuggestion(suggestion, product: product) }
            }
            .plainButton()
            .accessibilityIdentifier("\(identifier).suggestion.show")
            Button(String(localized: "Dismiss", comment: "kind:button")) {
                AIDecided.dismiss(reduceMotion: reduceMotion) { viewModel.dismissWaysToPaySuggestion(suggestion) }
            }
            .secondaryButton()
            .accessibilityIdentifier("\(identifier).suggestion.dismiss")
            Button(String(localized: "Accept", comment: "kind:button")) {
                Task { await viewModel.acceptWaysToPaySuggestion(suggestion, product: product) }
            }
            .rowActionButton()
            .accessibilityIdentifier("\(identifier).suggestion.accept")
        }
        .disabled(isAccepting)
    }

    /// What people have today; what's on the App Store when it's a change.
    private var now: String { suggestion.nowText(viewModel.waysToPay.state(for: product.id).value) }
}
