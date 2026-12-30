//
//  EngagementFact+MissingDays.swift
//  Atlas
//

import Foundation

extension EngagementFact {
    /// Empty days in a row are missing, not zero, when the app's usual
    /// traffic would have shown at least this many impressions in them:
    /// under 1 in 100 that chance alone leaves them empty.
    static let missingRunImpressions = 5.0

    /// The empty days between the first and the last of `facts` that no
    /// app this busy has by chance.
    static func missingDays(_ facts: [EngagementFact]) -> Set<AnalyticsDay> {
        let read = Set(facts.map(\.day))
        guard let first = read.min(), let last = read.max(), first < last else { return [] }
        let usual = Double(facts.reduce(0) { $0 + $1.impressions }) / Double(last.number - first.number + 1)
        var missing: Set<AnalyticsDay> = []
        var run: [AnalyticsDay] = []
        for day in AnalyticsPeriod(first: first, last: last).days {
            if read.contains(day) {
                if Double(run.count) * usual >= missingRunImpressions { missing.formUnion(run) }
                run = []
            } else {
                run.append(day)
            }
        }
        return missing
    }
}
