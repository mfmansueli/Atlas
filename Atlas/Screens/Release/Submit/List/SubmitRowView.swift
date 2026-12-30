//
//  SubmitRowView.swift
//  Atlas
//

import SwiftUI

/// One row of the Submit sheet: a checkbox or a round symbol, the name
/// with its pills, its lines and at most one button.
struct SubmitRowView: View {
    let row: SubmitRow
    let perform: (SubmitAction) -> Void

    var body: some View {
        HStack(alignment: .center, spacing: Spacing.medium) {
            main
            if let button = row.button {
                SubmitRowButton(button: button, rowTitle: row.title, perform: perform)
                    .accessibilityIdentifier("submit.row.\(row.id).button")
            }
        }
        .padding(.vertical, Spacing.small)
        .frame(minHeight: Metrics.submitRowHeight)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("submit.row.\(row.id)")
    }

    @ViewBuilder
    private var main: some View {
        switch row.lead {
        case let .checkbox(isOn, isEnabled):
            Toggle(isOn: Binding { isOn } set: { _ in perform(.toggle(row.id)) }) { texts }
                .toggleStyle(SubmitCheckboxStyle())
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(row.accessibilityText))
                .accessibilityAddTraits(.isToggle)
                .accessibilityValue(Text(verbatim: isOn ? "1" : "0"))
                .accessibilityAction { if isEnabled { perform(.toggle(row.id)) } }
                .accessibilityIdentifier("submit.check.\(row.id)")
                // Around the element too: VoiceOver says it's dimmed.
                .disabled(!isEnabled)
        case let .symbol(name):
            HStack(spacing: Spacing.medium) {
                Image(systemName: name)
                    .font(.system(size: Metrics.submitLeadSymbol))
                    .foregroundStyle(Palette.label2)
                    .frame(width: Metrics.submitLeadSize, height: Metrics.submitLeadSize)
                    .background(Palette.fill1, in: Circle())
                    .accessibilityHidden(true)
                texts
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(row.accessibilityText))
            .accessibilityIdentifier("submit.text.\(row.id)")
        case .none:
            texts
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(row.accessibilityText))
                .accessibilityIdentifier("submit.text.\(row.id)")
        }
    }

    private var texts: some View {
        VStack(alignment: .leading, spacing: Spacing.tiny) {
            FlowLayout(spacing: Spacing.small, lineSpacing: Spacing.tiny) {
                Text(row.title)
                    .atlasTextStyle(.headline)
                ForEach([row.tag, row.state].compactMap(\.self), id: \.self) { tag in
                    Pill(text: tag.text, style: tag.style.pill)
                        .fixedSize()
                }
            }
            ForEach(row.lines, id: \.self) { line in
                Text(line.text)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(line.tone == .warning ? Palette.warn : Palette.label2)
            }
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
