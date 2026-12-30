//
//  SubmitQuestionPage.swift
//  Atlas
//

import SwiftUI

/// One question before the list: What's New in a language, encryption or an
/// age rating question. Cancel (or Back) and Continue.
struct SubmitQuestionPage: View {
    @Bindable var model: SubmitSheetModel
    let question: SubmitQuestion

    var body: some View {
        SubmitPage(title: title, sentence: sentence, footer: footer) {
            VStack(alignment: .leading, spacing: Spacing.large) {
                if let error = model.release.submitError {
                    InlineMessage.warning(error.summary)
                        .help(error.details ?? "")
                        .accessibilityIdentifier("submit.error")
                }
                switch question {
                case let .whatsNew(locale): SubmitWhatsNewQuestion(model: model, locale: locale)
                case .encryption: SubmitEncryptionQuestion(answer: $model.encryption)
                case let .ageRating(question): SubmitAgeRatingQuestion(model: model, question: question)
                }
            }
        } buttons: {
            HStack(spacing: Spacing.small) {
                if model.isSaving {
                    ProgressView()
                        .controlSize(.small)
                }
                Button(model.isFirstQuestion ? String(localized: "Cancel") : String(localized: "Back")) { Task { await model.perform(.back) } }
                    .secondaryButton()
                    .accessibilityIdentifier("submit.back")
                Button(continueTitle) { Task { await model.continueQuestions() } }
                    .primaryButton(isDefault: true)
                    .disabled(!model.canContinue)
                    .accessibilityIdentifier("submit.continue")
            }
        }
        .id(question.id)
    }

    private var title: String {
        switch question {
        case let .whatsNew(locale):
            String(localized: "What’s New in \(locale.name)", comment: "kind:sheet-title · Submit sheet, a language without it")
        case .encryption: String(localized: "Does \(model.release.versionString) use encryption?")
        case let .ageRating(question): question.text
        }
    }

    /// "1 of 2 · The only language without it."
    private var sentence: String {
        [model.place, about].compactMap(\.self).joined(separator: " · ")
    }

    private var about: String {
        switch question {
        case .whatsNew:
            let count = model.questions.count { if case .whatsNew = $0 { true } else { false } }
            return count == 1
                ? String(localized: "The only language without it.", comment: "kind:description · Submit sheet, What’s New in one language")
                : String(localized: "\(count) languages don’t have it.", comment: "kind:description · Submit sheet, What’s New in several languages")
        case .encryption:
            return String(localized: "Apple asks this with every new version.", comment: "kind:description · Submit sheet, the encryption question")
        case let .ageRating(question): return question.explanation
        }
    }

    private var footer: String {
        switch question {
        case .whatsNew: ""
        case .encryption, .ageRating:
            String(localized: "It’s your answer to Apple. Atlas doesn’t choose it for you.", comment: "kind:description · Submit sheet, a question of Apple’s")
        }
    }

    private var continueTitle: String {
        if case let .whatsNew(locale) = question, case .suggested = model.whatsNew(locale)?.state {
            return String(localized: "Accept and Continue", comment: "kind:button · Submit sheet, accepts a suggested text and goes on")
        }
        return String(localized: "Continue")
    }
}
