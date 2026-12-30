//
//  AppInformationViewModel+SaveAnswers.swift
//  Atlas
//

import Foundation

/// The Overview's questions, saved from there (README-DS §19): Age Rating
/// goes to App Store Connect at once. App Compliance stays on this Mac,
/// because Apple's API has nothing that takes it; the version card then
/// says where to enter it.
extension AppInformationViewModel {
    func save(_ answers: [OverviewQuestion: OverviewQuestion.Choice.ID]) async throws {
        var ratings: [AgeRatingQuestion: AgeRatingAnswer] = [:]
        var rules: [ComplianceRule: Bool] = [:]
        for (question, id) in answers {
            switch question.subject {
            case let .ageRating(rating): ratings[rating] = AgeRatingAnswer(rawValue: id)
            case let .compliance(rule): rules[rule] = id == OverviewQuestion.yesID
            }
        }
        try await saveAgeRating(ratings)
        for (rule, isYes) in rules {
            keepCompliance(rule, isYes: isYes)
        }
    }

    private func saveAgeRating(_ ratings: [AgeRatingQuestion: AgeRatingAnswer]) async throws {
        guard !ratings.isEmpty else { return }
        guard let declarationID = loaded?.ids.ageRatingDeclarationID else { throw AppStoreConnectError.notFound(detail: nil) }
        // A version still waiting in Review & Push has no declaration in
        // App Store Connect yet: its answers are created with it.
        guard QueuedVersionPlaceholder(token: declarationID) == nil else {
            for (question, answer) in ratings {
                setAnswer(answer, for: question)
            }
            return
        }
        do {
            try await services.saveAgeRating(ratings, declarationID: declarationID)
        } catch {
            throw AgeRatingAnswerRefusal(error) ?? error
        }
        didSaveAgeRating(ratings)
    }

    private func keepCompliance(_ rule: ComplianceRule, isYes: Bool) {
        switch rule {
        case .traderStatus: decideTrader(isYes ? .trader : .nonTrader)
        case .medicalDevice: notes.compliance.regulatedMedicalDevice = isYes
        default: break
        }
    }
}
