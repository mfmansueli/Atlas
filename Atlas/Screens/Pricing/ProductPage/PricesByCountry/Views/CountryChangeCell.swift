//
//  CountryChangeCell.swift
//  Atlas
//

import SwiftUI

/// The Change cell (board 73): the open suggestion in the assistant's
/// colour ("→ R$ 129,90" with its change pill) and Accept and Dismiss for
/// this country; a waiting change's "was R$ 249,90", its pill and Undo; the
/// price App Store Connect has for a later day ("¥800 from Jan 5") with
/// Cancel; or a dash when nothing changes, or a grey line while Apple's
/// price points are read.
struct CountryChangeCell: View {
    let row: CountryPriceRow
    /// Apple's price points are being read: no suggestion yet.
    var isCheckingPrices = false
    let onOpen: () -> Void
    let onAccept: () -> Void
    let onDismiss: () -> Void
    let onUndo: () -> Void
    let onCancelScheduled: () -> Void

    var body: some View {
        HStack(spacing: Spacing.xSmall) {
            if let suggestion = row.suggestion, let change = row.suggestionChange {
                Button(action: onOpen) {
                    Text("\(Image(systemName: "arrow.right")) \(row.currency.format(suggestion.customerPrice))", comment: "kind:label")
                        .atlasTextStyle(.headline)
                        .foregroundStyle(Palette.ai)
                        .monospacedDigit()
                        .lineLimit(1)
                }
                .buttonStyle(.plain)
                .help(Text("Why this price", comment: "kind:tooltip"))
                .accessibilityLabel(Text("Suggested \(row.currency.format(suggestion.customerPrice)) in \(row.territory.name)", comment: "kind:accessibility-label"))
                .accessibilityIdentifier("countries.suggestion.\(row.id)")
                PriceChangePill(change: change)
                Spacer(minLength: Spacing.xxSmall)
                Button(String(localized: "Accept", comment: "kind:button"), systemImage: "checkmark", action: onAccept)
                    .labelStyle(.iconOnly)
                    .buttonStyle(.borderless)
                    .foregroundStyle(Palette.accent)
                    .help(Text("Accept", comment: "kind:help"))
                    .accessibilityLabel(Text("Accept \(row.currency.format(suggestion.customerPrice)) in \(row.territory.name)", comment: "kind:label"))
                    .accessibilityIdentifier("countries.accept.\(row.id)")
                Button(String(localized: "Dismiss", comment: "kind:button"), systemImage: "xmark", action: onDismiss)
                    .labelStyle(.iconOnly)
                    .buttonStyle(.borderless)
                    .foregroundStyle(Palette.label2)
                    .help(Text("Dismiss", comment: "kind:help"))
                    .accessibilityLabel(Text("Dismiss the suggestion for \(row.territory.name)", comment: "kind:label"))
                    .accessibilityIdentifier("countries.dismiss.\(row.id)")
            } else if let change = row.testChange, let was = row.wasText {
                // A running price test: the price before it and the move.
                Text(was)
                    .atlasTextStyle(.subheadline)
                    .foregroundStyle(Palette.label2)
                    .monospacedDigit()
                    .lineLimit(1)
                PriceChangePill(change: change)
                Spacer(minLength: Spacing.xxSmall)
            } else if let was = row.wasText {
                Text(was)
                    .atlasTextStyle(.subheadline)
                    .foregroundStyle(Palette.label2)
                    .monospacedDigit()
                    .lineLimit(1)
                if let change = row.pendingChange {
                    PriceChangePill(change: change)
                }
                Spacer(minLength: Spacing.xxSmall)
                Button(String(localized: "Undo", comment: "kind:button"), action: onUndo)
                    .plainButton()
                    .accessibilityLabel(Text("Undo the change in \(row.territory.name)", comment: "kind:label"))
                    .accessibilityIdentifier("countries.undo.\(row.id)")
            } else if let scheduled = row.scheduledText {
                // The price and its day always show: in a narrow column the
                // change's pill goes first, then the text takes two lines.
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: Spacing.xSmall) {
                        scheduledPrice(scheduled).lineLimit(1)
                        if let change = row.scheduledChange, change.direction != .none {
                            PriceChangePill(change: change)
                        }
                    }
                    scheduledPrice(scheduled).lineLimit(2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if row.canCancelScheduled {
                    Button(String(localized: "Cancel", comment: "kind:button"), action: onCancelScheduled)
                        .plainButton()
                        .accessibilityLabel(Text("Cancel \(scheduled) in \(row.territory.name)", comment: "kind:accessibility-label"))
                        .accessibilityIdentifier("countries.cancelScheduled.\(row.id)")
                }
            } else if isCheckingPrices, !row.isBase {
                SkeletonLine(fraction: SkeletonPattern.cardTitle, height: Metrics.skeletonBodyLine)
                    .accessibilityElement()
                    .accessibilityLabel(Text(PriceGridState.checkingText))
            } else {
                Text(verbatim: "—")
                    .foregroundStyle(Palette.label3)
                    .accessibilityLabel(Text("No change", comment: "kind:label"))
            }
        }
    }

    private func scheduledPrice(_ text: String) -> some View {
        Text(text)
            .atlasTextStyle(.subheadline)
            .foregroundStyle(Palette.label2)
            .monospacedDigit()
            .help(Text("Scheduled in App Store Connect", comment: "kind:tooltip"))
            .accessibilityIdentifier("countries.scheduled.\(row.id)")
    }
}
