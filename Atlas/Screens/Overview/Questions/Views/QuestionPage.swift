//
//  QuestionPage.swift
//  Atlas
//

import SwiftUI

/// One question: where it is, the question in plain words, Apple's name
/// for it, the answers, and what the chosen one changes. The up and down
/// arrows move through the answers.
struct QuestionPage: View {
    let model: OverviewQuestionsModel
    let question: OverviewQuestion

    @FocusState private var isChoosing: Bool
    @AccessibilityFocusState private var isOnTitle: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.large) {
            VStack(alignment: .leading, spacing: Spacing.xSmall) {
                Text(place)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .accessibilityIdentifier("question.place")
                Text(question.text)
                    .atlasTextStyle(.title1)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityFocused($isOnTitle)
                    .accessibilityIdentifier("question.title")
                Text(question.explanation)
                    .atlasTextStyle(.body)
                    .foregroundStyle(Palette.label2)
                    .accessibilityIdentifier("question.explanation")
            }
            .fixedSize(horizontal: false, vertical: true)
            VStack(spacing: Spacing.small) {
                ForEach(question.choices) { choice in
                    QuestionChoiceRow(choice: choice, isSelected: model.choice?.id == choice.id) { model.choose(choice.id) }
                }
            }
            .focusable()
            .focusEffectDisabled()
            .focused($isChoosing)
            .onMoveCommand { direction in
                switch direction {
                case .up: model.moveChoice(by: -1)
                case .down: model.moveChoice(by: 1)
                default: break
                }
            }
            // Its line is always there, so an answer never moves the buttons.
            Text(model.choice?.note ?? " ")
                .atlasTextStyle(.body)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityHidden(model.choice?.note == nil)
                .accessibilityIdentifier("question.note")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .onAppear { settle() }
        .onChange(of: question.id) { settle() }
    }

    /// "1 of 4 · Age Rating".
    private var place: String {
        String(
            localized: "\((model.index ?? 0) + 1) of \(model.questions.count) · \(question.topic)",
            comment: "kind:label · Apple’s questions, which one this is and where it’s kept"
        )
    }

    private func settle() {
        isChoosing = true
        isOnTitle = true
    }
}
