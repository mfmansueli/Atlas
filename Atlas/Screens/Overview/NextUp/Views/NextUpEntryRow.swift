//
//  NextUpEntryRow.swift
//  Atlas
//

import SwiftUI

/// One item of Next up on the Overview (board 97): the Loop row with its
/// pills, who brought it and how sure, a repeated decision's examples
/// with Show All, and its one action — Primary only on the list's first
/// item, tinted or secondary below.
struct NextUpEntryRow: View {
    let entry: NextUpEntry
    let isFirst: Bool
    let perform: (NextUpEffect) -> Void

    @State private var showsAllExamples = false

    var body: some View {
        NextUpItem(lead: NextUpLead(tone: entry.tone, systemImage: entry.systemImage), title: entry.title, why: entry.why) {
            ForEach(entry.pills, id: \.self) { pill in
                Pill(text: pill.text, style: pill.style)
            }
            if let source = entry.source {
                Pill(text: source, style: .outline)
            }
            if let howSure = entry.howSure {
                HowSureLabel(confidence: howSure)
            }
        } below: {
            if let examples = entry.examples {
                examplesLine(examples)
            }
        } action: {
            actionButton
        }
        .accessibilityLabel(Text(entry.accessibilityText))
        .accessibilityIdentifier("nextUp.item.\(entry.id)")
    }

    private func examplesLine(_ examples: NextUpEntry.Examples) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.xSmall) {
            Text(showsAllExamples ? examples.all.formatted(.list(type: .and)) : examples.summary)
                .atlasTextStyle(.subheadline)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
            if !showsAllExamples, examples.all.count > ReviewRiskNextUpSource.exampleCount {
                Button(String(localized: "Show All", comment: "kind:button · Next up, a repeated decision’s examples")) {
                    showsAllExamples = true
                }
                .plainButton()
            }
        }
    }

    @ViewBuilder
    private var actionButton: some View {
        let button = Button(entry.action.title) { perform(entry.action.effect) }
        if isFirst {
            button.primaryButton()
                .accessibilityIdentifier("nextUp.primary")
        } else {
            switch entry.action.style {
            case .tinted: button.rowActionButton()
            case .secondary: button.secondaryButton()
            case .assistant:
                Button { perform(entry.action.effect) } label: { AIStartLabel(entry.action.title) }
                    .secondaryButton()
            }
        }
    }
}
