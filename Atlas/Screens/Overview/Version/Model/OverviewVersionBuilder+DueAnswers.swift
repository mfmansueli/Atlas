//
//  OverviewVersionBuilder+DueAnswers.swift
//  Atlas
//

import Foundation

/// The age rating answers Apple wants from every app by a day, on the card
/// of a version that isn't being prepared: the same row as before
/// submitting, and the one button to press when nothing else is.
extension OverviewVersionBuilder {
    func withDueAnswers(_ content: OverviewVersionContent) -> OverviewVersionContent {
        guard let due = facts.ageRatingDeadline, let row = ageRatingRow else { return content }
        var content = content
        if let index = content.groups.firstIndex(where: { $0.id == "needs" }) {
            content.groups[index].rows.append(row)
        } else {
            content.groups.insert(OverviewRowGroup(id: "needs", title: Self.needsTitle, rows: [row]), at: 0)
        }
        guard facts.phase == .live else { return content }
        content.sentence = due.liveSentence
        let open = facts.openQuestions.count
        content.buttons.append(open > 0 ? answerButton(open) : checkAnswersButton)
        return content
    }
}
