//
//  ReviewRepliesNextUpSource.swift
//  Atlas
//

import Foundation

/// Reviews with a suggested reply waiting: they're answered in Reviews, so
/// the row goes there. Pro only: on Free the count is none.
struct ReviewRepliesNextUpSource: NextUpSource {
    var count: Int
    var date: Date

    func entries(in _: NextUpContext) -> [NextUpEntry] {
        guard count > 0 else { return [] }
        let line = String(localized: "The replies are written; you send them", comment: "kind:description · an Overview row, reviews to answer")
        return [NextUpEntry(
            impact: .reach,
            date: date,
            row: OverviewRowContent(
                id: "reviews.replies", tone: .ai, lead: .symbol("star.bubble"),
                title: count == 1
                    ? String(localized: "Answer 1 review", comment: "kind:title · an Overview row")
                    : String(localized: "Answer \(count) reviews", comment: "kind:title · an Overview row"),
                line: line, action: .effect(.open(.reviews, nil))
            ),
            menuDetail: line
        )]
    }
}
