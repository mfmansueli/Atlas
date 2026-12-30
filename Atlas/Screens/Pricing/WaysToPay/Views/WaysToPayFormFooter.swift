//
//  WaysToPayFormFooter.swift
//  Atlas
//

import SwiftUI

/// The end of a card being edited: why it can't be added yet, what it does,
/// then Cancel and Add to Review & Push.
struct WaysToPayFormFooter<Extra: View>: View {
    let way: WayToPay
    /// What Apple would refuse, as it's typed.
    let problem: String?
    /// What has to be done elsewhere first.
    let stop: String?
    let text: String
    var isWorking = false
    let canAdd: Bool
    let onCancel: () -> Void
    let onAdd: () -> Void
    @ViewBuilder var extra: () -> Extra

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            if let problem {
                InlineMessage.error(problem)
                    .accessibilityIdentifier("waysToPay.\(way.rawValue).problem")
            }
            if let stop {
                InlineMessage.warning(stop)
                    .accessibilityIdentifier("waysToPay.\(way.rawValue).stop")
            }
            Divider()
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Spacing.small) {
                    summary
                        .frame(minWidth: Metrics.paySummaryMinWidth, maxWidth: .infinity, alignment: .leading)
                    buttons
                }
                VStack(alignment: .leading, spacing: Spacing.small) {
                    summary
                    HStack {
                        Spacer(minLength: 0)
                        buttons
                    }
                }
            }
        }
    }

    private var summary: some View {
        Text(text)
            .atlasTextStyle(.callout)
            .foregroundStyle(Palette.label2)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("waysToPay.\(way.rawValue).summary")
    }

    private var buttons: some View {
        HStack(spacing: Spacing.small) {
            extra()
            Button(String(localized: "Cancel", comment: "kind:button"), action: onCancel)
                .secondaryButton()
                .accessibilityIdentifier("waysToPay.\(way.rawValue).cancel")
            Button(action: onAdd) {
                HStack(spacing: Spacing.xSmall) {
                    if isWorking {
                        ProgressView()
                            .controlSize(.small)
                            .accessibilityLabel(Text("Working out the other countries", comment: "kind:accessibility-label"))
                    }
                    Text("Add to Review & Push", comment: "kind:button")
                }
            }
            .primaryButton()
            .disabled(!canAdd || stop != nil || isWorking)
            .accessibilityIdentifier("waysToPay.\(way.rawValue).add")
        }
        .fixedSize()
    }
}
