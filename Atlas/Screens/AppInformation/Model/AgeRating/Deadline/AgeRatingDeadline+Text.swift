//
//  AgeRatingDeadline+Text.swift
//  Atlas
//

import Foundation

/// What each place says about the date. Before it: "due by January 12".
/// After it, words that stay true: Apple asked by then.
extension AgeRatingDeadline {
    /// The Overview's row and the sidebar: "2 questions, due by January 12".
    var rowLine: String {
        switch (count, isPast) {
        case (1, false): String(localized: "1 question, due by \(day)", comment: "kind:description · an Overview row, Age Rating; the date is Apple’s")
        case (1, true): String(localized: "1 question, due since \(day)", comment: "kind:description · an Overview row, Age Rating; the date is Apple’s")
        case (_, false):
            String(localized: "\(count) questions, due by \(day)", comment: "kind:description · an Overview row, Age Rating; the date is Apple’s")
        case (_, true):
            String(localized: "\(count) questions, due since \(day)", comment: "kind:description · an Overview row, Age Rating; the date is Apple’s")
        }
    }

    /// The row while other questions are open too: "5 questions, 2 due by
    /// January 12".
    func rowLine(ofAll total: Int) -> String {
        guard total > count else { return rowLine }
        return isPast
            ? String(
                localized: "\(total) questions, \(count) due since \(day)", comment: "kind:description · an Overview row, Age Rating; the date is Apple’s"
            )
            : String(
                localized: "\(total) questions, \(count) due by \(day)", comment: "kind:description · an Overview row, Age Rating; the date is Apple’s"
            )
    }

    /// Why, in the open row and on Age Rating.
    var why: String {
        isPast
            ? String(localized: "Apple asked every app for these by \(day), with or without an update.", comment: "kind:why · Age Rating’s questions with a date")
            : String(localized: "Apple wants these from every app by \(day), with or without an update.", comment: "kind:why · Age Rating’s questions with a date")
    }

    /// The version card of an app with nothing else to do.
    var liveSentence: String {
        switch (count, isPast) {
        case (1, false): String(localized: "Everyone gets it now. Apple needs 1 answer by \(day).", comment: "kind:description · version card, out for everyone")
        case (1, true): String(localized: "Everyone gets it now. Apple still needs 1 answer.", comment: "kind:description · version card, out for everyone")
        case (_, false):
            String(localized: "Everyone gets it now. Apple needs \(count) answers by \(day).", comment: "kind:description · version card, out for everyone")
        case (_, true): String(localized: "Everyone gets it now. Apple still needs \(count) answers.", comment: "kind:description · version card, out for everyone")
        }
    }

    /// Next up's line in the menu bar.
    var title: String {
        switch (count, isPast) {
        case (1, false): String(localized: "Answer 1 age rating question by \(day)", comment: "kind:title · Next up")
        case (1, true): String(localized: "Answer Apple’s age rating question", comment: "kind:title · Next up")
        case (_, false): String(localized: "Answer \(count) age rating questions by \(day)", comment: "kind:title · Next up")
        case (_, true): String(localized: "Answer Apple’s \(count) age rating questions", comment: "kind:title · Next up")
        }
    }

    /// Next up's second line, and what a version's own line adds.
    var needsLine: String {
        isPast
            ? String(localized: "Apple needed this by \(day)", comment: "kind:description · Next up, Apple’s date")
            : String(localized: "Apple needs this by \(day)", comment: "kind:description · Next up, Apple’s date")
    }

    /// The sidebar badge's words: "2 answers due by January 12".
    var badgeText: String {
        switch (count, isPast) {
        case (1, false): String(localized: "1 answer due by \(day)", comment: "kind:accessibility-label · sidebar badge, Apple’s date")
        case (1, true): String(localized: "1 answer due since \(day)", comment: "kind:accessibility-label · sidebar badge, Apple’s date")
        case (_, false): String(localized: "\(count) answers due by \(day)", comment: "kind:accessibility-label · sidebar badge, Apple’s date")
        case (_, true): String(localized: "\(count) answers due since \(day)", comment: "kind:accessibility-label · sidebar badge, Apple’s date")
        }
    }

    /// Age Rating's card in App Information's strip: "2 due Jan 12".
    var cardStatus: String {
        isPast
            ? String(localized: "\(count) due since \(shortDay)", comment: "kind:status · App Information page card, answers with Apple’s date")
            : String(localized: "\(count) due by \(shortDay)", comment: "kind:status · App Information page card, answers with Apple’s date")
    }

    /// Over Age Rating's questions, naming the ones that are open.
    var pageLine: String {
        let names = open.map { "“\($0.title)”" }.formatted(.list(type: .and))
        return isPast
            ? String(localized: "Answer \(names). Apple asked every app for this by \(day).", comment: "kind:warning · over Age Rating’s questions")
            : String(localized: "Answer \(names) by \(day). Apple asks every app, with or without an update.", comment: "kind:warning · over Age Rating’s questions")
    }
}
