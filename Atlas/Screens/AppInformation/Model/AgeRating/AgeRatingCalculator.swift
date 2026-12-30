//
//  AgeRatingCalculator.swift
//  Atlas
//

import Foundation

/// Works out the rating preview from the questionnaire, so the page can
/// show the result while you answer. It reads Apple's published tables
/// (`AgeRatingTable`): the highest row that lists one of the answers is the
/// rating, globally and in each country with a table of its own.
///
/// Where a country's table leaves an answer out (Korea doesn't list
/// real-money gambling, nor Brazil frequent contests), the row that stands
/// for the answer's global rating counts. An override moves every region
/// the same way: Apple says it "may override to a different rating value
/// per region" and doesn't publish which. Apple's own values, once the
/// answers are saved, are `AgeRatingTerritoryValues`.
enum AgeRatingCalculator {
    static func preview(for answers: AgeRatingAnswers, override: AgeRating? = nil) -> AgeRatingPreview {
        let calculated = rating(for: answers)
        let effective = max(calculated, override ?? calculated)
        let regions = AgeRatingRegion.allCases.map { ($0, value(in: $0, for: answers, override: override, effective: effective)) }
        return AgeRatingPreview(calculated: calculated, effective: effective, regions: Dictionary(uniqueKeysWithValues: regions))
    }

    /// The rating the answers give on their own.
    static func rating(for answers: AgeRatingAnswers) -> AgeRating {
        AgeRatingTable.global.row(for: answers)?.standsFor ?? .fourPlus
    }

    private static func value(
        in region: AgeRatingRegion,
        for answers: AgeRatingAnswers,
        override: AgeRating?,
        effective: AgeRating
    ) -> AgeRatingRegionValue {
        guard region != .australia else { return australia(answers, effective: effective) }
        // Not on the App Store there, so no regional rating.
        guard effective != .unrated else { return AgeRatingRegionValue(title: "—", apiValue: AgeRating.unrated.apiValue) }
        let table = region.table
        let listed = table.row(for: answers)
        // What the table leaves out, and an override, by the global rating.
        let unlisted = AgeRatingQuestion.allCases.filter { answers[$0].isPresent && !table.lists($0, answers[$0]) }
        let left = unlisted.isEmpty ? nil : rating(for: answers.only(unlisted))
        let standing = [left, override].compactMap(\.self).max().flatMap(table.row(standingFor:))
        let row = [listed, standing].compactMap(\.self).max { table.rank(of: $0) < table.rank(of: $1) }
        return AgeRatingRegionValue(row ?? table.rows[0])
    }

    /// Australia follows the global rating except for its two rows. R 18+
    /// shows with infrequent simulated gambling, whatever else is there.
    private static func australia(_ answers: AgeRatingAnswers, effective: AgeRating) -> AgeRatingRegionValue {
        let global = AgeRatingRegionValue(effective)
        guard effective != .unrated, let row = AgeRatingTable.australia.row(for: answers) else { return global }
        let isRestricted = AgeRatingTable.australia.rank(of: row) > 0
        return isRestricted || effective < .sixteenPlus ? AgeRatingRegionValue(row) : global
    }
}
