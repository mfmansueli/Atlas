//
//  OfferChangesCard.swift
//  Atlas
//

import SwiftUI

/// "Before and after each change" (board 101): per offer or price change,
/// its metrics with when it went live, before, after and the verdict with
/// how sure; Restore… (Plain) on the line that matters when it got worse,
/// which asks first and only queues the old values in Review & Push.
struct OfferChangesCard: View {
    @Bindable var model: OfferResultsModel
    let report: OfferResultsReport

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                Text(String(localized: "Before and after each change", comment: "kind:card-title"))
                    .atlasTextStyle(.title3)
                    .accessibilityAddTraits(.isHeader)
                Text(String(localized: "Each offer or price change is read for 28 days after it goes live.", comment: "kind:description"))
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Grid(alignment: .topLeading, horizontalSpacing: Spacing.medium, verticalSpacing: Spacing.small) {
                header
                ForEach(report.rows) { row in
                    if row.title != nil, row.id != report.rows.first?.id {
                        Divider().gridCellUnsizedAxes(.horizontal)
                    }
                    line(row)
                }
            }
            .padding(.top, Spacing.xSmall)
        }
        .confirmationDialog(
            String(localized: "Restore what was there before?", comment: "kind:sheet-title · Results' Restore…"),
            isPresented: isConfirmingRestore,
            presenting: model.restoreChange
        ) { change in
            Button(String(localized: "Add to Review & Push", comment: "kind:button")) { model.restore(change) }
                .accessibilityIdentifier("pricing.offerResults.restore.confirm")
            Button("Cancel", role: .cancel) { model.restoreChangeID = nil }
        } message: { change in
            Text(String(
                localized: "\(change.title). The old values wait in Review & Push until you push them; discard them there to undo.",
                comment: "kind:sheet-body · Results' Restore…: what, when, how to undo"
            ))
        }
        .accessibilityIdentifier("pricing.offerResults.changes")
    }

    private var header: some View {
        GridRow {
            ForEach(Self.columns, id: \.self) { title in
                Text(title)
                    .atlasTextStyle(.subheadline)
                    .foregroundStyle(Palette.label2)
            }
        }
        .accessibilityHidden(true)
    }

    private static var columns: [String] {
        [
            String(localized: "Change", comment: "kind:column"),
            String(localized: "Since", comment: "kind:column · Pricing → Results, the day an offer or price change started"),
            String(localized: "Before", comment: "kind:column"),
            String(localized: "After", comment: "kind:column"),
            String(localized: "Verdict", comment: "kind:column"),
        ]
    }

    private func line(_ row: OfferResultRow) -> some View {
        GridRow {
            VStack(alignment: .leading, spacing: Spacing.tiny) {
                if let title = row.title {
                    Text(title).atlasTextStyle(.headline).fixedSize(horizontal: false, vertical: true)
                }
                Text(row.metricText).atlasTextStyle(.subheadline).foregroundStyle(Palette.label2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            // VoiceOver reads the line once, on its first cell; Restore…
            // stays its own button.
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(row.accessibilityText))
            .accessibilityIdentifier("pricing.offerResults.row.\(row.metric.rawValue)")
            cell(row.live ?? "", note: row.liveNote)
            cell(row.beforeText, note: row.beforeNote)
            cell(row.afterText, note: row.afterNote)
            verdict(row)
        }
    }

    private func cell(_ text: String, note: String?) -> some View {
        VStack(alignment: .leading, spacing: Spacing.tiny) {
            Text(text).atlasTextStyle(.body).monospacedDigit().lineLimit(1)
            if let note {
                Text(note).atlasTextStyle(.subheadline).foregroundStyle(Palette.label2)
            }
        }
        .fixedSize()
        .accessibilityHidden(true)
    }

    private func verdict(_ row: OfferResultRow) -> some View {
        VStack(alignment: .leading, spacing: Spacing.tiny) {
            Group {
                if let verdict = row.verdict {
                    VerdictPill(verdict: verdict)
                }
                if let howSure = row.howSure {
                    HowSureLabel(confidence: howSure)
                }
                if let note = row.verdictNote {
                    Text(note).atlasTextStyle(.subheadline).foregroundStyle(Palette.label2).monospacedDigit()
                }
            }
            .accessibilityHidden(true)
            if row.canRestore, let change = report.change(id: row.changeID) {
                restore(change)
            }
        }
        .fixedSize()
    }

    @ViewBuilder
    private func restore(_ change: OfferResultChange) -> some View {
        if model.isRestoreQueued(change) {
            Pill(text: String(localized: "Queued"), systemImage: "checkmark", style: .accent)
                .accessibilityIdentifier("pricing.offerResults.restored")
        } else {
            Button(String(localized: "Restore…", comment: "kind:button · a change that got worse in Results")) {
                model.restoreChangeID = change.id
            }
            .plainButton()
            .accessibilityIdentifier("pricing.offerResults.restore")
        }
    }

    private var isConfirmingRestore: Binding<Bool> {
        Binding { model.restoreChangeID != nil } set: { if !$0 { model.restoreChangeID = nil } }
    }
}
