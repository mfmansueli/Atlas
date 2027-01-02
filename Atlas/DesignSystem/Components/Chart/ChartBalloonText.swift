//
//  ChartBalloonText.swift
//  Atlas
//

import Foundation

/// What a chart says about one of its marks (README-DS §37): the tooltip's
/// lines, and the same lines as VoiceOver reads them.
struct ChartBalloonText: Hashable {
    /// What the mark stands for: a day, a week or a range of prices.
    var title: String
    /// The title as VoiceOver reads it, where that's shorter: "December 16"
    /// for "Wednesday, December 16".
    var spokenTitle: String?
    /// The one number in large type: "97 downloads". With several series
    /// it's their total, where they have one.
    var value: String
    /// The mark's series, by their names in the legend and in its order.
    var rows: [ChartBalloonRow] = []
    /// One sentence, only when the number could mislead: too few people,
    /// still arriving.
    var note: String?

    /// "November 6, 131 downloads, search 104, other 27. Apple can still
    /// add to this day."
    var spoken: String {
        let facts = [spokenTitle ?? title, value] + rows.map { "\(Self.insideASentence($0.name)) \($0.value)" }
        return ["\(facts.joined(separator: ", ")).", note].compactMap(\.self).joined(separator: " ")
    }

    /// "Search" → "search"; "US base" and other capitals stay.
    private static func insideASentence(_ name: String) -> String {
        guard let first = name.first, name.dropFirst().first?.isLowercase == true else { return name }
        return first.lowercased() + name.dropFirst()
    }
}
