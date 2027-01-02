//
//  IdeasViewModel.swift
//  Atlas
//

import Foundation
import Observation

/// Ideas from Apple (README-DS §36): the words and phrases Apple Ads
/// suggests for the app, and what people search most in a category. The
/// keywords are Check Words' own (`WordsViewModel`), so both tabs change the
/// same field; the answers stay in `AppleAdsStore`, in memory.
@MainActor
@Observable
final class IdeasViewModel {
    let words: WordsViewModel
    /// The category the person chose; nil shows the app's own.
    private(set) var pickedGenre: AppleAdsGenre?
    /// The app's primary category in App Store Connect, once it was read.
    private(set) var categoryID: String?
    private(set) var isCategoryRead = false
    /// Why a list didn't come.
    private(set) var problems: [IdeasPart: AppleAdsError] = [:]
    private(set) var pause: IdeasPause?
    /// Counts Try Again, which asks for what didn't come.
    private(set) var attempts = 0
    var showsAllWords = false
    var showsAllPhrases = false

    init(words: WordsViewModel) {
        self.words = words
    }

    var appID: String { words.page.app.id }
    var ads: AppleAdsStore? { words.ads }

    // MARK: - The words

    /// What Apple suggests in the country; nil until it came.
    private var ideas: [AppleAdsIdea]? { ads?.ideas(for: appID, in: words.country) }

    /// Apple's words by the country's score. Several words together are a
    /// phrase, and go with the phrases.
    var wordRows: [IdeaRow] {
        let field = field
        return IdeaRow.inOrder((ideas ?? []).map(\.text).filter { !Self.isPhrase($0) }.map { word in
            IdeaRow(word: word, score: words.score(of: word), state: IdeaState(word, in: field))
        })
    }

    /// The phrases Apple suggests for the app, and the ones among the
    /// country's words, each once.
    var phraseRows: [PhraseRow] {
        let field = field
        var seen: Set<String> = []
        return PhraseRow.inOrder(phraseTexts.filter { seen.insert(StoreSearchQuery.key($0)).inserted }.map { phrase in
            PhraseRow(phrase, score: words.score(of: phrase), in: field)
        })
    }

    private var phraseTexts: [String] {
        (ideas ?? []).map(\.text).filter(Self.isPhrase) + (ads?.phrases(for: appID) ?? []).map(\.text)
    }

    private static func isPhrase(_ text: String) -> Bool {
        text.split(whereSeparator: \.isWhitespace).count > 1
    }

    /// What the app says already in this language.
    private var field: IdeaField {
        IdeaField(
            keywords: words.keywords, sent: words.sentKeywords, name: words.page.nextValue(.name, in: words.locale),
            subtitle: words.page.nextValue(.subtitle, in: words.locale), canEdit: words.canEdit
        )
    }

    // MARK: - The category

    var genre: AppleAdsGenre? { pickedGenre ?? categoryID.flatMap(AppleAdsGenre.init(categoryID:)) }

    /// The app's own category, when Apple Ads has no list for it.
    var categoryWithoutList: String? {
        guard genre == nil, let categoryID else { return nil }
        return AppCategory.name(for: categoryID)
    }

    var mostSearched: AppleAdsMostSearched? {
        genre.flatMap { ads?.mostSearched(in: $0, country: words.country) }
    }

    /// The category's words with their own week's score.
    var categoryRows: [IdeaRow] {
        let field = field
        return (mostSearched?.words ?? []).prefix(Self.shownInCategory).map { idea in
            IdeaRow(word: idea.text, score: idea.popularity.map(AppleAdsScore.value) ?? .none, state: IdeaState(idea.text, in: field))
        }
    }

    // MARK: - What shows

    static let shownWords = 10
    static let shownPhrases = 6
    static let shownInCategory = 6

    var hasNoIdeas: Bool { ideas?.isEmpty == true }

    /// The words are in their final order, or won't get a score for now.
    private var hasWords: Bool {
        ideas != nil && (isHere(.scores) || problems[.scores] != nil || pause != nil)
    }

    /// Nothing to show yet, and nothing in the way.
    var isAsking: Bool { !hasWords && pause == nil && problems[.words] == nil }

    func isReading(_ part: IdeasPart) -> Bool {
        !isHere(part) && problems[part] == nil
    }

    /// The popularity score didn't come for words that did.
    var scoreProblem: AppleAdsError? {
        guard ideas != nil else { return nil }
        return problems[.scores] ?? (ads?.phrases(for: appID) == nil ? nil : problems[.phrases])
    }

    /// Whether every idea needs a word taken out first.
    var needsRoom: Bool {
        let words = wordRows.map(\.state), phrases = phraseRows.map(\.state)
        return (words.contains(.needsRoom) || phrases.contains(.needsRoom)) && !words.contains(.fits) && !phrases.contains(.fits)
    }

    /// "4 characters left".
    var roomTitle: String {
        switch words.charactersLeft {
        case ..<0: String(localized: "\(-words.charactersLeft) over the limit", comment: "kind:title · Ideas from Apple, the keywords are too long")
        case 0: String(localized: "No characters left", comment: "kind:title · Ideas from Apple, the keywords are full")
        case 1: String(localized: "1 character left", comment: "kind:title · Ideas from Apple, the keywords are almost full")
        default: String(localized: "\(words.charactersLeft) characters left", comment: "kind:title · Ideas from Apple, the keywords are almost full")
        }
    }

    // MARK: - Reading

    var readKey: IdeasReadKey {
        IdeasReadKey(
            isShown: words.tab == .ideas, country: words.country, genre: pickedGenre, attempts: attempts, account: ads?.connection?.account.id
        )
    }

    func tryAgain() {
        problems = [:]
        attempts += 1
    }

    func show(_ genre: AppleAdsGenre) {
        pickedGenre = genre
        words.sheet = nil
    }

    /// Nothing else to ask for in it.
    func isHere(_ part: IdeasPart) -> Bool {
        switch part {
        case .words: ideas != nil
        case .scores: (ideas ?? []).allSatisfy { isScored($0.text) }
        case .category: genre == nil ? isCategoryRead : mostSearched != nil
        case .phrases: ads?.phrases(for: appID) != nil && textsToScoreForPhrases.allSatisfy(isScored)
        }
    }

    private func isScored(_ text: String) -> Bool {
        switch words.score(of: text) {
        case .value, .none: true
        case .reading, .unread: false
        }
    }

    /// The phrases, and the words each one needs.
    var textsToScoreForPhrases: [String] { phraseRows.flatMap { [$0.phrase] + $0.missing } }

    var textsToScore: [String] { (ideas ?? []).map(\.text) }

    func set(_ problem: AppleAdsError?, for part: IdeasPart) {
        problems[part] = problem
    }

    func startOver() {
        problems = [:]
        pause = nil
    }

    func setPause(_ wait: TimeInterval?) {
        pause = wait.map { IdeasPause(words: (ideas ?? []).count, wait: $0) }
    }

    func setCategory(_ id: String?) {
        categoryID = id
        isCategoryRead = true
    }
}
