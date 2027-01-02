//
//  IdeasViewModel+Deciding.swift
//  Atlas
//

import Foundation

// What the person does with an idea. Everything goes to the Store Page, which
// queues it for the next version, one change each.
extension IdeasViewModel {
    func add(_ row: IdeaRow) {
        guard row.state == .fits else { return }
        words.add(row.word)
    }

    /// The words the phrase still needs, together.
    func add(_ row: PhraseRow) {
        guard words.canEdit, row.state == .fits else { return }
        words.page.addKeywords(row.missing, in: words.locale)
    }

    func makeRoom(for texts: [String]) {
        words.sheet = .makeRoom(texts)
    }

    func choices(for texts: [String]) -> [RoomChoice] {
        RoomChoice.choices(adding: texts, to: words.keywords, score: words.score(of:))
    }

    /// Takes the chosen word out and adds the others: one change, one undo.
    func swap(_ choice: RoomChoice, for texts: [String]) {
        guard words.canEdit, choice.fits else { return }
        words.page.swapKeyword(choice.word, for: texts, in: words.locale)
        if let first = texts.first { words.pick(first) }
        words.sheet = nil
    }

    /// Under Make Room…'s title: "It needs 8 characters with the comma, and
    /// 4 are left. Choose a word to take out."
    func roomText(for texts: [String]) -> String {
        let room = IdeaRoom(adding: texts, to: words.keywords)
        let left = max(room.left, 0)
        return switch (texts.count, left) {
        case (1, 1):
            String(
                localized: "It needs \(room.needed) characters with the comma, and 1 is left. Choose a word to take out.",
                comment: "kind:description · Make Room"
            )
        case (1, _):
            String(
                localized: "It needs \(room.needed) characters with the comma, and \(left) are left. Choose a word to take out.",
                comment: "kind:description · Make Room"
            )
        case (_, 1):
            String(
                localized: "They need \(room.needed) characters with the commas, and 1 is left. Choose a word to take out.",
                comment: "kind:description · Make Room"
            )
        default:
            String(
                localized: "They need \(room.needed) characters with the commas, and \(left) are left. Choose a word to take out.",
                comment: "kind:description · Make Room"
            )
        }
    }
}
