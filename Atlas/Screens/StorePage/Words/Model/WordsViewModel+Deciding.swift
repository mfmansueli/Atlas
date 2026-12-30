//
//  WordsViewModel+Deciding.swift
//  Atlas
//

import Foundation

// What the person does with the words. Everything goes to the Store Page,
// which queues it for the next version.
extension WordsViewModel {
    /// Accept on the suggestion.
    func accept(_ suggestion: FieldSuggestion) {
        let text = swap.map(Self.acceptedText) ?? String(localized: "Accepted the keywords. Nothing is sent yet.", comment: "kind:toast · Check Words")
        // The word it brought is the one to look at now.
        if let added = swap?.added.first { pick(added) }
        page.accept([suggestion], toast: text)
    }

    func dismiss(_ suggestion: FieldSuggestion) {
        page.dismissSuggestion(suggestion)
    }

    func add(_ word: String) {
        let word = word.trimmingCharacters(in: .whitespacesAndNewlines)
        guard canEdit, fit(of: word).canAdd else { return }
        page.addKeyword(word, in: locale)
        pick(word)
        trying = ""
        sheet = nil
    }

    func remove(_ word: String) {
        guard canEdit else { return }
        page.removeKeyword(word, in: locale)
    }

    func fit(of word: String) -> WordFit {
        WordFit(word, keywords: keywords, name: page.nextValue(.name, in: locale), subtitle: page.nextValue(.subtitle, in: locale))
    }

    /// Back to the field, to write the words as text.
    func editAsText() {
        page.openEditor(locale, field: .keywords)
    }

    // MARK: - Words

    /// "Swapped “memories” for “prompts”. Nothing is sent yet."
    static func acceptedText(_ swap: WordSwap) -> String {
        if swap.removed.isEmpty {
            return String(localized: "Added \(WordSwap.quoted(swap.added)). Nothing is sent yet.", comment: "kind:toast · Check Words")
        }
        if swap.added.isEmpty {
            return String(localized: "Removed \(WordSwap.quoted(swap.removed)). Nothing is sent yet.", comment: "kind:toast · Check Words")
        }
        return String(localized: "Swapped \(WordSwap.quoted(swap.removed)) for \(WordSwap.quoted(swap.added)). Nothing is sent yet.", comment: "kind:toast · Check Words")
    }

    /// The suggestion as its card shows it: Atlas adds Apple's scores to
    /// the reason itself, since an assistant never gets them.
    func shown(_ suggestion: FieldSuggestion) -> FieldSuggestion {
        guard let text = scoresText else { return suggestion }
        var shown = suggestion
        let isEnded = suggestion.reason.last.map { ".!?…。".contains($0) } ?? true
        shown.reason = [suggestion.reason, text].filter { !$0.isEmpty }.joined(separator: isEnded ? " " : ". ")
        return shown
    }

    /// "Popularity 36, against 29 for “memories”.", for one word in place
    /// of another; nil without Apple Ads or for bigger changes.
    var scoresText: String? {
        guard hasPopularity, let swap, swap.added.count == 1, swap.removed.count <= 1, let added = swap.added.first else { return nil }
        let new = score(of: added)
        guard let removed = swap.removed.first else {
            return switch new {
            case let .value(score): String(localized: "Popularity \(score).", comment: "kind:why · Check Words, a suggested word's score")
            case .none: String(localized: "It has no popularity score.", comment: "kind:why · Check Words, a suggested word's score")
            case .reading, .unread: nil
            }
        }
        return switch (new, score(of: removed)) {
        case let (.value(new), .value(old)):
            String(localized: "Popularity \(new), against \(old) for “\(removed)”.", comment: "kind:why · Check Words, both words' scores")
        case let (.value(new), .none):
            String(localized: "Popularity \(new). “\(removed)” has no score.", comment: "kind:why · Check Words, both words' scores")
        case let (.none, .value(old)):
            String(localized: "It has no popularity score. “\(removed)” has \(old).", comment: "kind:why · Check Words, both words' scores")
        case (.none, .none):
            String(localized: "Neither word has a popularity score.", comment: "kind:why · Check Words, both words' scores")
        default: nil
        }
    }

    /// Under the table's title: what the numbers are, for which month.
    func tableText(now: Date = .now) -> String {
        guard hasPopularity else {
            return String(localized: "What Apple’s public search shows for each word.", comment: "kind:description · Check Words, over the table")
        }
        guard let month = ads?.month(in: country)?.title(now: now) else {
            return String(
                localized: "Popularity is Apple’s score, 1 to 100. It isn’t a number of searches.",
                comment: "kind:description · Check Words, over the table"
            )
        }
        return String(
            localized: "Popularity is Apple’s score, 1 to 100, for \(month). It isn’t a number of searches.",
            comment: "kind:description · Check Words, over the table"
        )
    }

    /// "From Apple’s public search, today."
    static func sourceText(_ date: Date, calendar: Calendar = .current) -> String {
        calendar.isDateInToday(date)
            ? String(localized: "From Apple’s public search, today.", comment: "kind:note · Check Words, under a word's apps")
            : String(localized: "From Apple’s public search, yesterday.", comment: "kind:note · Check Words, under a word's apps")
    }
}
