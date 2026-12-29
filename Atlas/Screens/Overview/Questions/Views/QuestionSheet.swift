//
//  QuestionSheet.swift
//  Atlas
//

import SwiftUI

/// Apple's questions, one at a time (README-DS §19): parts for how far it
/// is, the question, and Finish Later · Back · Continue. The last step
/// shows every answer, with Back · Save Answers.
struct QuestionSheet: View {
    let model: OverviewQuestionsModel
    /// Apple has the answers.
    let onSaved: (OverviewQuestionsModel) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.large) {
            QuestionProgressBar(parts: parts)
            Group {
                if let question = model.question {
                    QuestionPage(model: model, question: question)
                } else {
                    QuestionReviewPage(model: model)
                }
            }
            if let error = model.error {
                InlineMessage.warning(error.summary)
                    .help(error.details ?? "")
                    .accessibilityIdentifier("question.error")
            }
            footer
        }
        .padding(.horizontal, Spacing.xxLarge)
        .padding(.top, Spacing.xxLarge)
        .padding(.bottom, Spacing.xLarge)
        .frame(width: Metrics.questionSheetWidth)
        .interactiveDismissDisabled(model.isSaving)
        // Esc on the last step, which has no Finish Later: the answers stay.
        .onExitCommand { if !model.isSaving { dismiss() } }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("question.sheet")
    }

    private var footer: some View {
        HStack(spacing: Spacing.small) {
            if model.question == nil {
                back
            } else {
                Button(String(localized: "Finish Later", comment: "kind:button · Apple’s questions: closes the sheet and keeps the answers")) { dismiss() }
                    .secondaryButton()
                    .controlSize(.large)
                    .keyboardShortcut(.cancelAction)
                    .accessibilityIdentifier("question.later")
            }
            Spacer(minLength: Spacing.medium)
            if model.isSaving {
                ProgressView()
                    .controlSize(.small)
                    .accessibilityLabel(Text(String(localized: "Saving your answers", comment: "kind:loading · Apple’s questions")))
            }
            if model.question == nil {
                Button(String(localized: "Save Answers", comment: "kind:button · Apple’s questions: saves them in App Store Connect")) {
                    Task {
                        guard await model.save() else { return }
                        onSaved(model)
                        dismiss()
                    }
                }
                .primaryButton(isDefault: true)
                .disabled(model.isSaving)
                .accessibilityIdentifier("question.save")
            } else {
                if model.canGoBack { back }
                Button(String(localized: "Continue")) { model.next() }
                    .primaryButton(isDefault: true)
                    .disabled(!model.canContinue)
                    .accessibilityIdentifier("question.continue")
            }
        }
    }

    private var back: some View {
        Button(String(localized: "Back")) { model.back() }
            .secondaryButton()
            .controlSize(.large)
            .disabled(model.isSaving)
            .accessibilityIdentifier("question.back")
    }

    private var parts: [QuestionProgressBar.Part] {
        model.questions.indices.map { index in
            if index == model.index { return .current }
            return model.isAnswered(model.questions[index]) ? .done : .open
        }
    }
}
