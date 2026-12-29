//
//  QuestionReviewPage.swift
//  Atlas
//

import SwiftUI

/// "Check your answers": each question with its answer and Change, before
/// they're saved.
struct QuestionReviewPage: View {
    let model: OverviewQuestionsModel

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.large) {
            VStack(alignment: .leading, spacing: Spacing.xSmall) {
                Text(String(
                    localized: "\(answered) of \(model.questions.count) answered", comment: "kind:status · Check your answers, how many have one"
                ))
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
                .accessibilityIdentifier("question.review.count")
                Text(String(localized: "Check your answers", comment: "kind:sheet-title · Apple’s questions, the last step"))
                    .atlasTextStyle(.title1)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("question.review.title")
                Text(explanation)
                    .atlasTextStyle(.body)
                    .foregroundStyle(Palette.label2)
                    .accessibilityIdentifier("question.review.explanation")
            }
            .fixedSize(horizontal: false, vertical: true)
            VStack(spacing: 0) {
                ForEach(model.questions) { question in
                    if question.id != model.questions.first?.id { Divider() }
                    row(question)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var answered: Int { model.questions.count(where: model.isAnswered) }

    private func row(_ question: OverviewQuestion) -> some View {
        let answer = question.choice(model.answers[question.id])?.title ?? ""
        return HStack(alignment: .firstTextBaseline, spacing: Spacing.medium) {
            VStack(alignment: .leading, spacing: Spacing.tiny) {
                Text(question.text)
                    .atlasTextStyle(.body)
                    .foregroundStyle(Palette.label2)
                Text(answer)
                    .atlasTextStyle(.headline)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("question.review.\(question.id)")
            Button(String(localized: "Change")) { model.change(question) }
                .plainButton()
                .accessibilityLabel(Text(String(
                    localized: "Change the answer to “\(question.text)”", comment: "kind:accessibility-label · Check your answers"
                )))
                .accessibilityIdentifier("question.change.\(question.id)")
        }
        .padding(.vertical, Spacing.small)
        .disabled(model.isSaving)
    }

    /// Says what happens to the ones Apple's API doesn't take.
    private var explanation: String {
        let compliance = model.questions.count { !$0.isAgeRating }
        if compliance == 0 {
            return String(
                localized: "Saving puts them in App Store Connect right away. You can change them later in App Information.",
                comment: "kind:description · Check your answers"
            )
        }
        if compliance == model.questions.count {
            return String(
                localized: "Atlas keeps them here. Apple takes App Compliance answers only on its website, so you enter them there too.",
                comment: "kind:description · Check your answers, only App Compliance"
            )
        }
        return String(
            localized: "Saving puts the Age Rating ones in App Store Connect right away. App Compliance you enter on Apple’s website.",
            comment: "kind:description · Check your answers, Age Rating and App Compliance"
        )
    }
}
