//
//  OverviewQuestionBuilder.swift
//  Atlas
//

import Foundation

/// The questions a version still waits on, in the order they're asked: Age
/// Rating's, then the App Compliance ones a Yes or a No answers. A filing,
/// a license or China mainland's declarations aren't: App Information asks
/// for those.
struct OverviewQuestionBuilder {
    var appName: String
    var ageRating: AgeRatingAnswers
    var override: AgeRating?

    init(appName: String, ageRating: AgeRatingAnswers = AgeRatingAnswers(), override: AgeRating? = nil) {
        self.appName = appName
        self.ageRating = ageRating
        self.override = override
    }

    static let complianceRules: [ComplianceRule] = [.traderStatus, .medicalDevice]

    func questions(unanswered: [AgeRatingQuestion], compliance: ComplianceReport?) -> [OverviewQuestion] {
        let rules = Self.complianceRules.filter { rule in compliance.map { Self.isAsked(rule, in: $0) } ?? false }
        return unanswered.map(question) + rules.map(question)
    }

    /// A rule a Yes or a No answers now. A trader Apple couldn't verify is
    /// put right in App Information.
    static func isAsked(_ rule: ComplianceRule, in report: ComplianceReport) -> Bool {
        guard complianceRules.contains(rule), report.state(of: rule) == .needsAnswer else { return false }
        return rule != .traderStatus || report.trader == .notProvided
    }

    // MARK: - Age Rating

    func question(_ question: AgeRatingQuestion) -> OverviewQuestion {
        let words = OverviewQuestionText(appName: appName)
        return OverviewQuestion(
            subject: .ageRating(question), text: words.text(question), explanation: words.explanation(question),
            choices: orderedAnswers(question).map { answer in
                OverviewQuestion.Choice(
                    id: answer.rawValue, title: words.title(answer), detail: words.detail(answer, to: question),
                    note: note(answer, to: question)
                )
            }
        )
    }

    /// Yes before No, as people say it; the levels from none to often.
    private func orderedAnswers(_ question: AgeRatingQuestion) -> [AgeRatingAnswer] {
        question.hasLevels ? question.answers : question.answers.reversed()
    }

    /// What the answer changes: the rating everywhere, else in the country
    /// that rates it by itself. Nil when it changes nothing.
    func note(_ answer: AgeRatingAnswer, to question: AgeRatingQuestion) -> String? {
        guard answer.isPresent else { return nil }
        var answered = ageRating
        answered[question] = answer
        let before = AgeRatingCalculator.preview(for: ageRating, override: override)
        let after = AgeRatingCalculator.preview(for: answered, override: override)
        if after.effective == .unrated {
            return String(localized: "Apple doesn’t publish apps with this.", comment: "kind:description · what an answer to Apple changes")
        }
        if after.effective != before.effective {
            let rating = after.effective.title
            guard question == .socialMedia else {
                return String(localized: "\(appName)’s age rating becomes \(rating).", comment: "kind:description · what an answer to Apple changes")
            }
            return String(
                localized: "\(appName)’s age rating becomes \(rating), and its page says it includes social media.",
                comment: "kind:description · what an answer to Apple changes"
            )
        }
        if let changed = [AgeRatingRegion.brazil, .australia, .korea, .vietnam].first(where: { after.regions[$0] != before.regions[$0] }) {
            return note(after.title(in: changed), in: changed)
        }
        guard question == .socialMedia else { return nil }
        return String(localized: "\(appName)’s page will say it includes social media.", comment: "kind:description · what an answer to Apple changes")
    }

    /// "In Brazil, Alba's rating becomes A16."
    private func note(_ rating: String, in region: AgeRatingRegion) -> String {
        switch region {
        case .brazil:
            String(localized: "In Brazil, \(appName)’s rating becomes \(rating).", comment: "kind:description · what an answer to Apple changes")
        case .australia:
            String(localized: "In Australia, \(appName)’s rating becomes \(rating).", comment: "kind:description · what an answer to Apple changes")
        case .korea:
            String(localized: "In Korea, \(appName)’s rating becomes \(rating).", comment: "kind:description · what an answer to Apple changes")
        case .vietnam:
            String(localized: "In Vietnam, \(appName)’s rating becomes \(rating).", comment: "kind:description · what an answer to Apple changes")
        }
    }

    // MARK: - App Compliance

    func question(_ rule: ComplianceRule) -> OverviewQuestion {
        let words = OverviewComplianceText(appName: appName)
        return OverviewQuestion(
            subject: .compliance(rule), text: words.text(rule), explanation: words.explanation(rule),
            choices: [
                OverviewQuestion.Choice(
                    id: OverviewQuestion.yesID, title: words.yesTitle(rule), detail: words.yesDetail(rule), note: words.yesNote(rule)
                ),
                OverviewQuestion.Choice(id: OverviewQuestion.noID, title: words.noTitle(rule), detail: words.noDetail(rule)),
            ]
        )
    }
}
