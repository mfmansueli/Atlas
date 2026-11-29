//
//  ResultRow.swift
//  Atlas
//

import SwiftUI

/// One change in Results (README-DS §18.4, board 98): the Loop row with
/// the section's symbol, the verdict and how sure, then the context —
/// which day of 28, the places that didn't get it, the other changes in
/// the same days — and Keep / Restore… when it's worse.
struct ResultRow: View {
    let entry: ResultEntry
    var actions = ResultRowActions()

    var body: some View {
        NextUpItem(lead: NextUpLead(tone: entry.tone, systemImage: entry.systemImage), title: entry.title, why: entry.why) {
            if let verdict = entry.verdict {
                VerdictPill(verdict: verdict, howSure: entry.howSure)
            }
        } below: {
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                context
            }
        } action: {
            buttons
        }
        .accessibilityLabel(Text(entry.accessibilityText))
        .accessibilityIdentifier("results.row.\(entry.id)")
    }

    @ViewBuilder
    private var context: some View {
        switch entry.stage {
        case let .waiting(version):
            HStack(alignment: .firstTextBaseline, spacing: Spacing.xSmall) {
                hint(String(localized: "Goes live after \(version)’s review", comment: "kind:hint · Results row, waiting to go live"))
                Text(verbatim: "·").foregroundStyle(Palette.label3)
                Button(String(localized: "Submit for Review…"), action: actions.submit)
                    .plainButton()
                    .accessibilityIdentifier("results.submit")
            }
        case let .live(reading):
            hint(reading.line)
                .accessibilityIdentifier("results.reading")
            if let comparison = entry.comparison {
                hint(comparison)
                    .accessibilityIdentifier("results.comparison")
            }
            if let others = entry.otherChangesText {
                HStack(alignment: .firstTextBaseline, spacing: Spacing.xSmall) {
                    hint(others)
                    Text(verbatim: "·").foregroundStyle(Palette.label3)
                    Button(String(localized: "Show"), action: actions.showOthers)
                        .plainButton()
                }
            }
            if entry.result != nil {
                Button(String(localized: "Show Details"), action: { actions.details(entry) })
                    .plainButton()
                    .accessibilityIdentifier("results.details")
            }
        }
    }

    @ViewBuilder
    private var buttons: some View {
        if entry.needsDecision {
            Button(String(localized: "Keep", comment: "kind:button · Results, a worse change")) { actions.keep(entry) }
                .secondaryButton()
                .accessibilityIdentifier("results.keep")
            if entry.canRestore {
                Button(String(localized: "Restore…", comment: "kind:button · Results, a worse change")) { actions.restore(entry) }
                    .rowActionButton()
                    .accessibilityIdentifier("results.restore")
            }
        } else if entry.change.kind == .prices, entry.verdict == nil {
            Button(String(localized: "Open Pricing Results", comment: "kind:button"), action: actions.openPricing)
                .secondaryButton()
        }
    }

    private func hint(_ text: String) -> some View {
        Text(text)
            .atlasTextStyle(.subheadline)
            .foregroundStyle(Palette.label2)
            .fixedSize(horizontal: false, vertical: true)
    }
}
