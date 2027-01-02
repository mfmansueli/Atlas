//
//  OneThingRow.swift
//  Atlas
//

import SwiftUI

/// A detail of the one thing: a label, its value, and Change… where it can
/// change.
struct OneThingRow: View {
    let label: String
    let value: String
    /// What Change… changes, for VoiceOver: "Change how many".
    var changeLabel = ""
    var identifier = ""
    var onChange: (() -> Void)?

    var body: some View {
        VStack(spacing: 0) {
            Divider()
            HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
                HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
                    Text(label)
                        .atlasTextStyle(.callout)
                        .foregroundStyle(Palette.label2)
                        .frame(width: Metrics.oneThingLabelWidth, alignment: .leading)
                    Text(value)
                        .atlasTextStyle(.body)
                        .monospacedDigit()
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: "\(label), \(value)"))
                .accessibilityIdentifier(identifier)
                if let onChange {
                    Button(action: onChange) { Text("Change…") }
                        .buttonStyle(.link)
                        .accessibilityLabel(Text(changeLabel))
                        .accessibilityIdentifier("\(identifier).change")
                }
            }
            .padding(.vertical, Spacing.small)
            .frame(minHeight: Metrics.oneThingRowHeight)
        }
    }
}
