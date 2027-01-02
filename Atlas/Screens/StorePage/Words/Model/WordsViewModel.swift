//
//  WordsViewModel.swift
//  Atlas
//

import Foundation
import Observation

/// Check Words (README-DS §25, §36): one language's keywords for the next
/// version, what Apple's public search shows for each in one country and,
/// with Apple Ads connected, Apple's popularity score.
///
/// The words are the Store Page's own (`StorePageViewModel`): they're read
/// from it and changed through it, so there's one undo, one queue and one
/// rule about when they can change. This only keeps what's shown here.
@MainActor
@Observable
final class WordsViewModel {
    let page: StorePageViewModel
    let locale: StoreLocale
    private(set) var country: String
    /// The word the person picked, as `StoreSearchQuery.key`.
    private(set) var picked: String?
    /// Changing it keeps the words as they are.
    var tab: WordsTab
    var sheet: WordsSheet?
    /// What's typed in Try a Word.
    var trying: String
    private(set) var readings: [StoreSearchQuery: WordReading] = [:]
    /// Why the words that wait do; nil when none does.
    private(set) var waitIsRefusal: Bool?
    /// Popularity didn't come, and why.
    private(set) var popularityError: AppleAdsError?
    /// Counts Try Again, which asks for what didn't come.
    private(set) var attempts = 0
    /// Nil in previews without the app's.
    private(set) var ads: AppleAdsStore?
    /// The words the last look at the queue had waiting for a push.
    @ObservationIgnored private var waiting: (keywords: String, added: [String])?

    init(page: StorePageViewModel, place: WordsPlace, ads: AppleAdsStore? = nil) {
        self.page = page
        self.ads = ads
        locale = place.locale
        country = (place.country ?? place.locale.regionCode).uppercased()
        picked = place.word.map(StoreSearchQuery.key)
        tab = place.tab
        sheet = place.sheet
        trying = place.trying
    }

    /// The window's connection, once the page is on screen.
    func use(_ ads: AppleAdsStore?) {
        self.ads = ads
        ads?.load()
    }

    // MARK: - The words

    var keywords: String { page.nextValue(.keywords, in: locale) }

    /// Each word once, in the field's order.
    var words: [String] { WordSwap.words(in: keywords) }

    var canEdit: Bool { page.nextListing?.canEdit(.keywords) == true && page.isVersionEditable }

    /// Why the words can't change now, e.g. Apple has the version.
    var lockReason: String? { canEdit ? nil : page.context?.lockReason }

    var isPending: Bool { page.nextListing?.draft(.keywords, in: locale).isPending == true }

    /// "88 of 100", counted as App Store Connect does.
    var countText: String {
        String(localized: "\(KeywordAnalysis.limit.count(keywords)) of \(KeywordAnalysis.limit.maximum)", comment: "kind:badge · Check Words, how much of the field is used")
    }

    /// How many characters the next words can have, commas included; under
    /// zero when the field is over already.
    var charactersLeft: Int { KeywordAnalysis.limit.maximum - KeywordAnalysis.limit.count(keywords) }

    var isOverLimit: Bool { charactersLeft < 0 }

    /// The field has little room left: its count turns to warn.
    var isNearLimit: Bool { KeywordAnalysis.limit.count(keywords) >= Metrics.wordNearLimitCount }

    /// "Keywords, 96 of 100 characters, not pushed".
    var fieldSpeech: String {
        let count = KeywordAnalysis.limit.count(keywords), limit = KeywordAnalysis.limit.maximum
        return isPending
            ? String(localized: "Keywords, \(count) of \(limit) characters, not pushed", comment: "kind:accessibility-label · Check Words, the chips")
            : String(localized: "Keywords, \(count) of \(limit) characters", comment: "kind:accessibility-label · Check Words, the chips")
    }

    /// The words App Store Connect has, as of the last read or push.
    var sentKeywords: String { page.nextListing?.draft(.keywords, in: locale).remote ?? "" }

    /// The word is only on this Mac: App Store Connect doesn't have it yet.
    func isAdded(_ word: String) -> Bool {
        let key = StoreSearchQuery.key(word)
        return !WordSwap.words(in: sentKeywords).contains { StoreSearchQuery.key($0) == key }
    }

    // MARK: - The suggestion

    var suggestion: FieldSuggestion? { page.shownSuggestion(.keywords, in: locale, filter: .all) }

    /// The words the suggestion takes out and brings in.
    var swap: WordSwap? { suggestion.flatMap { WordSwap(from: keywords, to: $0.value) } }

    // MARK: - What shows

    var hasPopularity: Bool { ads?.isConnected == true }

    var rows: [WordRow] {
        let rows = words.map { WordRow(word: $0, reading: reading(of: $0), score: score(of: $0)) }
        return hasPopularity ? WordRow.byPopularity(rows) : rows
    }

    func reading(of word: String) -> WordReading {
        readings[query(for: word)] ?? .reading
    }

    func score(of word: String) -> AppleAdsScore {
        ads?.score(of: word, in: country) ?? .unread
    }

    /// The row in the accent: the picked one, or the word a suggestion
    /// would take out, else the first.
    var selectedRow: String? {
        if let picked, words.contains(where: { StoreSearchQuery.key($0) == picked }) { return picked }
        if let removed = swap?.removed.first { return StoreSearchQuery.key(removed) }
        return rows.first?.id
    }

    /// The word whose apps show beside the table: the picked one, or the
    /// one a suggestion brings.
    var shownWord: String? {
        let all = words + (swap?.added ?? [])
        if let picked, let word = all.first(where: { StoreSearchQuery.key($0) == picked }) { return word }
        return swap?.added.first ?? swap?.removed.first ?? rows.first?.word
    }

    func pick(_ word: String) {
        picked = StoreSearchQuery.key(word)
    }

    /// A chip's click: its word's apps, which are in Your Words.
    func showApps(of word: String) {
        pick(word)
        tab = .yours
    }

    /// The row above or below, for the arrow keys.
    func pickRow(by offset: Int) {
        let ids = rows.map(\.id)
        guard !ids.isEmpty else { return }
        let index = selectedRow.flatMap(ids.firstIndex) ?? 0
        picked = ids[min(max(index + offset, 0), ids.count - 1)]
    }

    var countries: WordsCountries {
        let listing = page.nextListing
        return WordsCountries(
            locale: locale, pages: Set((listing?.locales ?? [locale]).map(\.code)), primary: listing?.primaryLocale ?? locale, appName: page.app.name
        )
    }

    /// The same words in another country.
    func show(country: String) {
        self.country = country.uppercased()
        popularityError = nil
        sheet = nil
    }

    // MARK: - Reading

    func query(for word: String) -> StoreSearchQuery {
        StoreSearchQuery(word, country: country, kind: StoreSearchKind(platform: page.pages?.platform))
    }

    /// What the page asks for, so it asks again when this changes: the
    /// country, the words, and Try Again.
    var readKey: WordsReadKey {
        WordsReadKey(country: country, words: (swap?.added ?? []) + words, attempts: attempts, account: ads?.connection?.account.id)
    }

    func tryAgain() {
        popularityError = nil
        attempts += 1
    }

    func set(_ reading: WordReading, for query: StoreSearchQuery) {
        readings[query] = reading
    }

    func setWait(isRefusal: Bool?) {
        waitIsRefusal = isRefusal
    }

    func setPopularityError(_ error: AppleAdsError?) {
        popularityError = error
    }

    /// The note over the table while words wait for their turn.
    var pause: WordsPause? {
        guard let waitIsRefusal, words.contains(where: { reading(of: $0) == .waiting }) else { return nil }
        return WordsPause(isRefused: waitIsRefusal, done: words.count { reading(of: $0).facts != nil }, total: words.count)
    }

    var failedCount: Int { words.count { reading(of: $0) == .failed } }

    // MARK: - After a push

    /// Follows the words into App Store Connect: a text that waited, and is
    /// there now, was sent. Between the push and the next read the page
    /// shows the older text, so the words are kept until they come back.
    func followPush() {
        if isPending {
            let live = page.liveText(.keywords, in: locale) ?? ""
            waiting = (keywords, WordSwap(from: live, to: keywords)?.added ?? [])
        } else if let sent = waiting, sent.keywords == keywords {
            waiting = nil
            page.toast = ToastMessage(text: sentText(sent.added))
        }
    }

    /// "Sent. People can find Lumen by “prompts” once 1.4 is out."
    func sentText(_ added: [String]) -> String {
        let version = page.context?.nextNumber ?? ""
        guard !added.isEmpty, added.count <= WordSwap.namedInReview else {
            return String(localized: "Sent. The new keywords count once \(version) is out.", comment: "kind:toast · Check Words, after a push")
        }
        return String(
            localized: "Sent. People can find \(page.app.name) by \(WordSwap.quoted(added)) once \(version) is out.", comment: "kind:toast · Check Words, after a push"
        )
    }
}
