//
//  AgeRatingValues.swift
//  Atlas
//

import Foundation

/// The Age Rating page's values: the questionnaire and the override.
struct AgeRatingValues: Hashable, Sendable {
    var answers = AgeRatingAnswers()
    /// "Rate higher than calculated"; nil when off.
    var override: AgeRating?
    /// The rating App Store Connect shows now in most countries, e.g. "4+";
    /// nil before the questionnaire was ever answered.
    var currentRating: String?
    /// Apple's own rating in each country, for the answers it has; nil when
    /// it couldn't be read.
    var territories: AgeRatingTerritoryValues?
    /// The declaration's attributes as App Store Connect sent them, for
    /// conflict checks: an unanswered boolean is `null`, not false.
    var apiValues: [String: AppInformationAPIValue] = [:]

    /// Whether App Store Connect has an answer for it (an unanswered
    /// question reads as None or No).
    func isAnswered(_ question: AgeRatingQuestion) -> Bool {
        if case .null = apiValues[question.apiKey] ?? .null { return false }
        return true
    }

    /// The questions App Store Connect has no answer for.
    var unanswered: [AgeRatingQuestion] {
        AgeRatingQuestion.allCases.filter { !isAnswered($0) }
    }

    /// `kidsAgeBand`: `FIVE_AND_UNDER`, `SIX_TO_EIGHT` or `NINE_TO_ELEVEN`
    /// when the app is in the Kids Category; nil otherwise.
    var kidsAgeBand: String? { apiValues[Self.kidsAgeBandKey]?.stringValue }

    /// The app is in the Kids Category: "For Kids" is its to use (2.3.8).
    var isKidsCategory: Bool { !(kidsAgeBand ?? "").isEmpty }

    /// The declaration's attribute name.
    static let kidsAgeBandKey = "kidsAgeBand"

    var preview: AgeRatingPreview {
        AgeRatingCalculator.preview(for: answers, override: override)
    }

    /// The answers are the ones App Store Connect has.
    var hasSavedAnswers: Bool {
        let saved = AgeRatingAnswers(attributes: apiValues)
        return AgeRatingQuestion.allCases.allSatisfy { answers[$0] == saved[$0] }
    }

    /// The ratings "Rate higher than calculated" offers: above the
    /// calculated one, or above Apple's when that one is lower, so Atlas's
    /// calculation never hides a rating Apple would take. The one picked now
    /// always shows.
    var overrideChoices: [AgeRating] {
        var base = preview.calculated
        if hasSavedAnswers, let apple = AgeRating.allCases.first(where: { $0.title == currentRating }) { base = min(base, apple) }
        let choices = AgeRating.overrides(above: base)
        guard let override, override != .unrated, !choices.contains(override) else { return choices }
        return (choices + [override]).sorted()
    }
}
