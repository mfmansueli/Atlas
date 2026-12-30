//
//  SubmitAgeRatingQuestion.swift
//  Atlas
//

import SwiftUI

/// One age rating question, with the same words and choices as on the
/// Overview.
struct SubmitAgeRatingQuestion: View {
    @Bindable var model: SubmitSheetModel
    let question: OverviewQuestion

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            ForEach(question.choices) { choice in
                QuestionChoiceRow(choice: choice, isSelected: model.ageRating[question.id] == choice.id) { model.ageRating[question.id] = choice.id }
            }
            // Its line is always there, so an answer never moves the buttons.
            Text(note ?? " ")
                .atlasTextStyle(.body)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityHidden(note == nil)
        }
    }

    private var note: String? { question.choice(model.ageRating[question.id])?.note }
}
