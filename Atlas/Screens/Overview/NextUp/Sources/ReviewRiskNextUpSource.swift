//
//  ReviewRiskNextUpSource.swift
//  Atlas
//

import Foundation

/// What App Review may stop on: what's likely to be rejected leads, a link
/// other languages miss widens reach, and what's only worth a look comes
/// last.
struct ReviewRiskNextUpSource: NextUpSource {
    var report: ReviewRiskReport
    /// Another line already asks for the age rating answers.
    var hidesUnansweredAgeRating = false

    func entries(in context: NextUpContext) -> [NextUpEntry] {
        let words = OverviewRiskText(
            version: context.version ?? report.versionString ?? "", checkedAt: report.checkedAt, primaryLocale: context.primaryLocale,
            appName: context.appName
        )
        return report.risks.filter { !hidesUnansweredAgeRating || $0.id != Self.unansweredAgeRatingID }.map { risk in
            let isInTheWay = OverviewRiskText.isInTheWay(risk, primary: context.primaryLocale)
            let row = words.row(risk, canPutOff: !isInTheWay)
            return NextUpEntry(
                impact: isInTheWay ? .blocksAppReview : .polish, date: report.checkedAt, row: row, menuDetail: row.line ?? risk.check.name
            )
        }
    }

    static let unansweredAgeRatingID = "\(ReviewRiskCheckID.ageRating.rawValue):unanswered"

    /// The languages a risk shows in, in its evidence's order.
    static func locales(of risk: ReviewRisk) -> [String] {
        var seen: Set<String> = []
        return risk.evidence.compactMap(\.locale).filter { seen.insert($0).inserted }
    }
}
