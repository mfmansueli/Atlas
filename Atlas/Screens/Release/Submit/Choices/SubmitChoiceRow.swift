//
//  SubmitChoiceRow.swift
//  Atlas
//

import SwiftUI

/// One answer to choose in the Submit sheet: a radio, its name and what it
/// means, with a line under it.
struct SubmitChoiceRow: View {
    let title: String
    var detail: String?
    let isSelected: Bool
    var isEnabled = true
    let identifier: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.medium) {
                Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                    .font(.system(size: Metrics.questionRadioSize))
                    .foregroundStyle(isSelected ? Palette.accent : isEnabled ? Palette.label2 : Palette.separator2)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Spacing.tiny) {
                    Text(title)
                        .atlasTextStyle(.headline)
                        .foregroundStyle(isEnabled ? Palette.label : Palette.label2)
                    if let detail {
                        Text(detail)
                            .atlasTextStyle(.callout)
                            .foregroundStyle(Palette.label2)
                    }
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, Spacing.small)
            .frame(minHeight: Metrics.submitRowHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(SubmitRowButtonStyle())
        .disabled(!isEnabled)
        .accessibilityLabel(Text([title, detail].compactMap(\.self).joined(separator: ". ")))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier(identifier)
    }
}
