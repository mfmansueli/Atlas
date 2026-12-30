//
//  AnalyticsContext.swift
//  Atlas
//

import Foundation

/// What the rest of Atlas knows that explains a number: which page
/// each territory sees, how it was translated, whose screenshots it shows,
/// and how its price sits against purchasing power. Everything is optional:
/// a part that couldn't be read is simply not mentioned.
struct AnalyticsContext: Hashable, Sendable {
    var primaryLocale: StoreLocale?
    /// The languages the App Store page has.
    var pageLocales: [StoreLocale] = []
    /// Languages whose page is mostly machine-translated.
    var machineTranslated: Set<String> = []
    /// Languages with screenshots of their own; nil when not read.
    var screenshotLocales: Set<String>?
    /// Each device's languages with screenshots, from the live sets; nil
    /// when not read.
    var screenshotCoverage: ScreenshotCoverage?
    /// Each language's `appStoreVersionLocalizations` ID, which the live
    /// screenshot sets are read with.
    var versionLocalizations: [StoreLocale: String] = [:]
    /// By territory alpha-2.
    var prices: [String: TerritoryPriceContext] = [:]
    /// What the app sells; nil when not read.
    var products: SoldProducts?
    /// Retention messages live on the App Store; nil when not read.
    var liveRetentionMessages: Int?

    /// Each language's keywords field, once the store page was read.
    var keywords: [KeywordRoom] = []

    static let empty = AnalyticsContext()

    /// Takes what the version's live sets show: the languages with
    /// screenshots of their own, and each device's.
    mutating func setScreenshots(_ live: LiveScreenshots) {
        let coverage = ScreenshotCoverage(live: live, pageLocales: pageLocales)
        screenshotCoverage = coverage
        screenshotLocales = coverage.locales
    }

    /// The page most people in a territory see: the one in the language
    /// most of them use, when the App Store shows it there and the app has
    /// it, else the one in the territory's default language, else the
    /// primary one (`StoreLanguageTable`). A page in the same language
    /// stands for another region's: en-US where the App Store has en-GB.
    func locale(for territory: String) -> StoreLocale? {
        for code in shownCodes(in: territory) {
            if let page = page(in: code) { return page }
        }
        return primaryLocale
    }

    /// Whether the page shown there is in a language of its App Store. No
    /// page in its language is said only when Apple shows that language
    /// there: in the Philippines the App Store is in English, whatever
    /// people speak, so an English page is as written as it can be.
    func textState(for territory: String) -> PageTextState? {
        guard !pageLocales.isEmpty, let locale = locale(for: territory) else { return nil }
        if missingLanguage(for: territory) != nil { return .noPage }
        return machineTranslated.contains(locale.code) ? .machineTranslated : .written
    }

    /// The language most people in `territory` use, or its App Store's
    /// default one, when the app has no page in it: a page Apple would show
    /// there. Nil when it has one, or the pages aren't known.
    func missingLanguage(for territory: String) -> String? {
        guard !pageLocales.isEmpty, let wanted = shownCodes(in: territory).first else { return nil }
        return page(in: wanted) == nil ? wanted : nil
    }

    /// Every page someone in `territory` could be shown, whatever language
    /// their device is in: the app's page in each language of the App Store
    /// there, and the primary one for those the app hasn't got.
    private func reachablePages(in territory: String) -> Set<String> {
        var offered = StoreLanguageTable.codes(in: territory)
        if offered.isEmpty { offered = shownCodes(in: territory) }
        let pages = offered.map { page(in: $0) ?? primaryLocale }
        return Set((pages.isEmpty ? [primaryLocale] : pages).compactMap { $0?.code })
    }

    /// The territories where nobody can be shown a page in `localeCodes`:
    /// what they did while those pages changed is what would have happened
    /// anyway. Empty without the app's pages.
    func territories(
        without localeCodes: [String], among territories: [String] = TerritoryCatalog.standard.territories.map(\.alpha2)
    ) -> Set<String> {
        guard !pageLocales.isEmpty, !localeCodes.isEmpty else { return [] }
        let changed = Set(localeCodes)
        return Set(territories.filter { reachablePages(in: $0).isDisjoint(with: changed) })
    }

    /// The languages a territory's page is looked for in, first one first.
    private func shownCodes(in territory: String) -> [String] {
        let main = StoreLanguageTable.mainCode(in: territory)
        let fallback = StoreLanguageTable.defaultCode(in: territory)
        // A country Apple's table doesn't have: its likely language.
        guard main != nil || fallback != nil else { return [StoreLanguageTable.likelyLanguage(in: territory)].compactMap(\.self) }
        return [main, fallback].compactMap(\.self)
    }

    /// The app's page in `code`, else one in the same language.
    private func page(in code: String) -> StoreLocale? {
        if let exact = pageLocales.first(where: { $0.code == code }) { return exact }
        let language = StoreLanguageTable.language(of: code)
        let same = pageLocales.filter { StoreLanguageTable.language(of: $0.code) == language }
        // Of several, the primary one: what Apple falls back to.
        return same.first { $0 == primaryLocale } ?? same.first
    }

    /// Whether the territory's page shows its own language's screenshots;
    /// nil when not known.
    func hasOwnScreenshots(for territory: String) -> Bool? {
        guard let screenshotLocales, let locale = locale(for: territory) else { return nil }
        return screenshotLocales.contains(locale.code)
    }

    /// The territories in `territories` whose page is one of `localeCodes`;
    /// empty when the languages aren't known.
    func territories(showing localeCodes: [String], among territories: [String] = TerritoryCatalog.standard.territories.map(\.alpha2)) -> Set<String> {
        guard !localeCodes.isEmpty, !pageLocales.isEmpty else { return [] }
        let wanted = Set(localeCodes)
        return Set(territories.filter { locale(for: $0).map { wanted.contains($0.code) } ?? false })
    }

    /// Where a change to the pages in `localeCodes` is measured: the
    /// territories most people see them in. While the app's languages
    /// aren't known, those whose main language it is; for one that's no
    /// country's main language (Catalan, French in Canada), those whose
    /// App Store offers it. Empty (every territory) when no language is
    /// named, or none has it.
    func territories(
        changedBy localeCodes: [String], among territories: [String] = TerritoryCatalog.standard.territories.map(\.alpha2)
    ) -> Set<String> {
        let showing = self.territories(showing: localeCodes, among: territories)
        guard showing.isEmpty, !localeCodes.isEmpty else { return showing }
        let changed = Set(localeCodes)
        let main = territories.filter { StoreLanguageTable.mainCode(in: $0).map(changed.contains) ?? false }
        return Set(main.isEmpty ? territories.filter { !changed.isDisjoint(with: StoreLanguageTable.codes(in: $0)) } : main)
    }
}
