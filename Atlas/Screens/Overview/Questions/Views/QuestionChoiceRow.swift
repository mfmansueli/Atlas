//
//  QuestionChoiceRow.swift
//  Atlas
//

import SwiftUI

/// One answer: a 48 pt radio row. Nothing is chosen until the person does.
struct QuestionChoiceRow: View {
    let choice: OverviewQuestion.Choice
    let isSelected: Bool
    let action: () -> Void

    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.medium) {
                Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                    .resizable()
                    .frame(width: Metrics.questionRadioSize, height: Metrics.questionRadioSize)
                    .foregroundStyle(isSelected ? Palette.accent : Palette.label2)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Spacing.tiny) {
                    Text(choice.title)
                        .atlasTextStyle(.headline)
                    if let detail = choice.detail {
                        Text(detail)
                            .atlasTextStyle(.callout)
                            .foregroundStyle(Palette.label2)
                    }
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, Spacing.medium)
            .padding(.vertical, Spacing.xSmall)
            .frame(minHeight: Metrics.questionChoiceHeight)
            .background(isSelected ? Palette.accentTint : Palette.fill1, in: shape)
            .overlay {
                shape.strokeBorder(
                    isSelected ? Palette.accent : (contrast == .increased ? Palette.separator2 : Palette.separator),
                    lineWidth: isSelected ? Metrics.questionChoiceEdge : 0.5
                )
            }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text([choice.title, choice.detail].compactMap(\.self).joined(separator: ". ")))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("question.choice.\(choice.id)")
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
    }
}

#Preview {
    VStack {
        QuestionChoiceRow(choice: OverviewQuestion.Choice(id: "yes", title: "Yes", detail: "Others can see a person’s location"), isSelected: true) {}
        QuestionChoiceRow(choice: OverviewQuestion.Choice(id: "no", title: "No", detail: "Alba never shows it to anyone else"), isSelected: false) {}
    }
    .padding()
    .frame(width: Metrics.questionSheetWidth)
}
