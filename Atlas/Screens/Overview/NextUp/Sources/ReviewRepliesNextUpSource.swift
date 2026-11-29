//
//  ReviewRepliesNextUpSource.swift
//  Atlas
//

import Foundation

/// Reviews with a suggested reply waiting (board 97): “2 reviews need a
/// reply · Replies are suggested · Review”. Pro only: on Free the count is
/// none.
struct ReviewRepliesNextUpSource: NextUpSource {
    var count: Int
    var date: Date

    func entries(in _: NextUpContext) -> [NextUpEntry] {
        guard count > 0 else { return [] }
        let review = String(localized: "Review")
        return [NextUpEntry(
            id: "reviews.replies",
            impact: .reach,
            date: date,
            tone: .ai,
            systemImage: "star.bubble",
            title: count == 1 ? String(localized: "1 review needs a reply") : String(localized: "\(count) reviews need a reply"),
            why: String(localized: "Replies are suggested in each language; nothing is sent until you send it.", comment: "kind:description · Next up"),
            pills: [NextUpEntry.Pill(text: String(localized: "Suggested", comment: "kind:pill · Next up"), style: .machineTranslated)],
            action: NextUpAction(title: review, style: .secondary, effect: .open(.reviews, nil)),
            menuDetail: String(localized: "Replies are suggested · \(review)", comment: "kind:description · menu bar, Next up line")
        )]
    }
}
