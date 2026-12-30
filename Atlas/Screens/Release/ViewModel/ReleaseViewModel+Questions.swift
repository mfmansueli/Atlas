//
//  ReleaseViewModel+Questions.swift
//  Atlas
//

import Foundation

// What the version still has to be told before it can go, asked in the
// Submit sheet before the list. Answers stay on this Mac until Submit.
extension ReleaseViewModel {
    private var questionBuilder: OverviewQuestionBuilder {
        let ageRating = appInformationModel()?.ageRating
        return OverviewQuestionBuilder(appName: app.name, ageRating: ageRating?.answers ?? AgeRatingAnswers(), override: ageRating?.override)
    }

    /// Apple's age rating questions without an answer in App Store Connect.
    private var ageRatingQuestions: [OverviewQuestion] {
        guard let unanswered = submissionFacts?.unansweredAgeRating else { return [] }
        return questionBuilder.questions(unanswered: unanswered, compliance: nil)
    }

    /// The ones answered here or on the Overview: Submit sends them first.
    var ageRatingDrafts: [OverviewQuestion: OverviewQuestion.Choice.ID] {
        let questions = ageRatingQuestions
        let answers = questionDrafts.answers(for: app.id, to: questions)
        return Dictionary(uniqueKeysWithValues: questions.compactMap { question in answers[question.id].map { (question, $0) } })
    }

    func answer(_ question: OverviewQuestion, with choice: OverviewQuestion.Choice.ID) {
        var answers = questionDrafts.answers(for: app.id)
        answers[question.id] = choice
        questionDrafts.set(answers, for: app.id)
    }

    /// What stops the version, less what's answered here and goes with
    /// Submit.
    var openBlockers: [SubmissionBlocker] {
        let answered = Set(ageRatingDrafts.keys.map(\.id))
        return submissionBlockers.compactMap { blocker in
            guard case let .ageRating(unanswered) = blocker else { return blocker.stopsSubmit ? blocker : nil }
            let left = unanswered.filter { !answered.contains(questionBuilder.question($0).id) }
            return left.isEmpty ? nil : .ageRating(unanswered: left)
        }
    }

    /// What the version still asks, in order.
    var submitQuestions: [SubmitQuestion] {
        SubmitQuestion.all(blockers: openBlockers, whatsNew: whatsNewRows) { questionBuilder.questions(unanswered: $0, compliance: nil) }
    }

    /// The first thing that stops the version and isn't asked in the sheet.
    var blockerOutsideSheet: SubmissionBlocker? {
        let rows = whatsNewRows
        return openBlockers.first { !SubmitQuestion.isAsked($0, rows: rows) }
    }

    /// Saves the age rating answers in App Store Connect, before anything
    /// is submitted. They stay here when it couldn't.
    func saveAgeRating() async -> Bool {
        let answers = ageRatingDrafts
        guard !answers.isEmpty, let information = appInformationModel() else { return true }
        do {
            try await information.save(answers)
            let saved = Set(answers.keys.map(\.id))
            questionDrafts.set(questionDrafts.answers(for: app.id).filter { !saved.contains($0.key) }, for: app.id)
            appInformationReads += 1
            return true
        } catch {
            submitError = AppleErrorCopy(String(localized: "Your age rating answers weren’t saved.", comment: "kind:error · Submit sheet"), error: error)
            return false
        }
    }
}
