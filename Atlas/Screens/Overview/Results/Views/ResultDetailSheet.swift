//
//  ResultDetailSheet.swift
//  Atlas
//

import SwiftUI

/// A result's details (board 98): the verdict and the day, the chart with
/// the places that didn't change dashed, then Before · After · Other
/// changes · How sure, and Keep / Restore… when it's worse.
struct ResultDetailSheet: View {
    let entry: ResultEntry
    let series: ResultSeries?
    var appName: String
    var actions = ResultRowActions()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.large) {
            header
            if let series {
                ResultChartView(series: series)
            }
            facts
            if entry.canRestore {
                Text(ResultRestorePlan(change: entry.change, appName: appName).footer)
                    .atlasTextStyle(.subheadline)
                    .foregroundStyle(Palette.label2)
            }
            buttons
        }
        .padding(Spacing.xLarge)
        .frame(width: Metrics.resultDetailSheetWidth)
        .accessibilityIdentifier("results.detail")
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            FlowLayout(spacing: Spacing.xSmall) {
                Text(entry.title)
                    .atlasTextStyle(.title3)
                    .accessibilityAddTraits(.isHeader)
                if let verdict = entry.verdict {
                    VerdictPill(verdict: verdict, howSure: entry.howSure)
                }
            }
            if let reading = entry.reading {
                Text(reading.line)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
            }
        }
    }

    private var facts: some View {
        Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: Spacing.medium, verticalSpacing: Spacing.small) {
            if let result = entry.result {
                row(String(localized: "Before", comment: "kind:label · Results detail"), "\(result.main.before.text) · \(result.before.text)")
                row(String(localized: "After", comment: "kind:label · Results detail"), "\(result.main.after.text) · \(result.after.text)")
            }
            if let comparison = entry.comparison {
                row(String(localized: "Elsewhere", comment: "kind:label · Results detail"), comparison)
            }
            row(
                String(localized: "Other changes", comment: "kind:label · Results detail"),
                entry.otherChangesText ?? String(localized: "None in these days", comment: "kind:description · Results detail")
            )
            if let howSure = entry.howSure {
                row(String(localized: "How sure", comment: "kind:label · Results detail"), howSure.word)
            }
        }
    }

    private func row(_ label: String, _ value: String) -> some View {
        GridRow {
            Text(label)
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
            Text(value)
                .atlasTextStyle(.callout)
                .monospacedDigit()
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var buttons: some View {
        HStack(spacing: Spacing.small) {
            Spacer()
            if entry.needsDecision {
                Button(String(localized: "Keep", comment: "kind:button · Results, a worse change")) {
                    actions.keep(entry)
                    dismiss()
                }
                .secondaryButton()
                if entry.canRestore {
                    Button(String(localized: "Restore…", comment: "kind:button · Results, a worse change")) {
                        dismiss()
                        actions.restore(entry)
                    }
                    .rowActionButton()
                }
            }
            Button(String(localized: "Done")) { dismiss() }
                .primaryButton(isDefault: true)
        }
    }
}
