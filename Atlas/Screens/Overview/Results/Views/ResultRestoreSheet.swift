//
//  ResultRestoreSheet.swift
//  Atlas
//

import SwiftUI

/// Restore… on a worse result (README-DS §9 level 3, board 98): what goes
/// back, who sees it, when and how to undo, then Restore, which only puts
/// the old value in Review & Push.
struct ResultRestoreSheet: View {
    let plan: ResultRestorePlan
    let restore: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.large) {
            VStack(alignment: .leading, spacing: Spacing.xSmall) {
                Text(plan.title)
                    .atlasTextStyle(.title3)
                    .accessibilityAddTraits(.isHeader)
                Text(plan.subtitle)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: Spacing.medium, verticalSpacing: Spacing.small) {
                ForEach(plan.lines, id: \.label) { line in
                    GridRow {
                        Text(line.label)
                            .atlasTextStyle(.callout)
                            .foregroundStyle(Palette.label2)
                        Text(line.value)
                            .atlasTextStyle(.callout)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            Text(plan.note)
                .atlasTextStyle(.subheadline)
                .foregroundStyle(Palette.label2)
            HStack(spacing: Spacing.small) {
                Spacer()
                Button(String(localized: "Cancel")) { dismiss() }
                    .secondaryButton()
                    .keyboardShortcut(.cancelAction)
                Button(plan.confirmTitle) {
                    restore()
                    dismiss()
                }
                .primaryButton(isDefault: true)
                .accessibilityIdentifier("results.restore.confirm")
            }
        }
        .padding(Spacing.xLarge)
        .frame(width: Metrics.resultRestoreSheetWidth)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("results.restoreSheet")
    }
}
