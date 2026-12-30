//
//  AppInformationViewModel+AgeRatingDeadline.swift
//  Atlas
//

import Foundation

// The age rating answers Apple wants from every app by a day, and queued
// answers that follow the app info they're written into.
extension AppInformationViewModel {
    /// Nil before the pages loaded, once both have an answer (a queued one
    /// counts), and without the questionnaire.
    func ageRatingDeadline(now: Date? = nil) -> AgeRatingDeadline? {
        guard content?.ids.ageRatingDeclarationID != nil else { return nil }
        return AgeRatingDeadline(unanswered: unansweredAgeRatingQuestions, now: now ?? self.now())
    }

    /// Each version's app info has its own questionnaire: once App Store
    /// Connect has the next version, answers queued for the one on the App
    /// Store go into the new one.
    func retargetAgeRatingChanges() {
        guard let content, let declarationID = content.ids.ageRatingDeclarationID else { return }
        let path = "/v1/ageRatingDeclarations/\(declarationID)"
        let queued = changes.filter { builder.page(of: $0) == .ageRating }
        let stale = queued.filter { change in change.requests.contains { $0.path != path } }
        guard !stale.isEmpty else { return }
        let values = builder.ageRating(content.ageRating, with: queued)
        let reason = notes.overrideReason
        for old in stale {
            let key = String(old.id.dropFirst(builder.changeID(.ageRating, "").count))
            let new: PendingChange? = if let question = AgeRatingQuestion(rawValue: key) {
                builder.ageAnswerChange(
                    question, from: content.ageRating, to: values.answers[question], source: old.source, confirmed: old.blockedReason == nil
                )
            } else {
                builder.overrideChange(from: content.ageRating, to: values.override, reason: reason, source: old.source)
            }
            apply(new, id: old.id)
        }
    }
}
