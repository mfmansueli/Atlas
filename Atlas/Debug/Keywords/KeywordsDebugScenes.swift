//
//  KeywordsDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Board 111's DEBUG scenes (`-AtlasDebugScene <id>`): Check Words on Lumen
/// Journal 1.4's English keywords. Ids that end in `p` and `kw-pub` have
/// only Apple's public search; the others Apple Ads too.
///
/// - `kw-pub`, `kw-ads` (“mood” chosen), `kw-nopop` (“self care”, which has
///   no score), `kw-conn` (Connect Apple Ads), `kw-lost` (Apple Ads refuses
///   the key).
/// - `kw-sug`: Claude Code suggests “prompts” in place of “memories”;
///   `kw-acc` accepted; `kw-rp` in Review & Push; `kw-done` pushed.
/// - `kw-uk`, `kw-ukp`: the same words in the United Kingdom, where Lumen has
///   no page of its own; `kw-country`: Change Country….
/// - `kw-add`, `kw-addp`: Try a Word with “prompts”; `kw-added`,
///   `kw-addedp` added; `kw-rpa` in Review & Push; `kw-adone`, `kw-adonep`
///   pushed.
/// - `kw-limit`: Apple asked for a pause; `kw-full`: the minute is used up;
///   `kw-load`, `kw-err`: the first read, and no answer; `kw-lock`: Apple has
///   the version, so the words can only be read.
///
/// `-AtlasDebugIncreaseContrast YES` draws any of them in Increase Contrast.
enum KeywordsDebugScenes {
    static let ids = [
        "kw-pub", "kw-ads", "kw-nopop", "kw-conn", "kw-lost", "kw-sug", "kw-acc", "kw-rp", "kw-done", "kw-uk", "kw-ukp", "kw-country",
        "kw-add", "kw-addp", "kw-added", "kw-addedp", "kw-rpa", "kw-adone", "kw-adonep", "kw-limit", "kw-full", "kw-load", "kw-err", "kw-lock",
    ]

    /// The scenes that start with Apple Ads connected.
    static let connectedIDs: Set<String> = [
        "kw-ads", "kw-nopop", "kw-lost", "kw-sug", "kw-acc", "kw-rp", "kw-done", "kw-uk", "kw-country", "kw-add", "kw-added", "kw-rpa", "kw-adone",
        "set-accounts-ads", "set-accounts-ads-lost",
    ]

    /// The launch's Apple Ads: a made-up connection for the scenes that
    /// have one, and canned answers for all of them.
    @MainActor
    static func appleAds(for id: String) -> AppleAdsStore {
        if IdeasDebugScenes.ids.contains(id) { return IdeasDebugScenes.appleAds(for: id) }
        let isLost = id == "kw-lost" || id == "set-accounts-ads-lost"
        let store = appleAds(isConnected: connectedIDs.contains(id), service: DebugAppleAdsService(problem: isLost ? DebugAppleAdsService.refusal : nil))
        if isLost { Task { try? await store.read([AppleAdsStore.trialWord], in: AppleAdsStore.trialCountry) } }
        return store
    }

    @MainActor
    static func appleAds(isConnected: Bool, service: DebugAppleAdsService) -> AppleAdsStore {
        let secrets = InMemorySecretStore()
        if isConnected {
            let ids = AppleAdsIDs(clientID: "SEARCHADS.example", teamID: "SEARCHADS.example", keyID: "example-key")
            let connection = AppleAdsConnection(credentials: AppleAdsCredentials(ids: ids, key: AppleAdsKey()), account: DebugAppleAdsService.account)
            try? AppleAdsVault(secrets: secrets).save(connection)
        }
        return AppleAdsStore(secrets: secrets, service: service)
    }

    /// One for the launch: a scene is made again on every render, and the
    /// page and the release card have to follow the same version.
    @MainActor private static let writing = SampleReleaseState(.prepare)
    @MainActor private static let inReview = SampleReleaseState(.review)
    @MainActor private static let lookups = Dictionary(uniqueKeysWithValues: ids.map { ($0, KeywordsSampleData.lookup(search(for: $0))) })

    private static func search(for id: String) -> KeywordsSampleData.Search {
        switch id {
        case "kw-limit": .asksForPause
        case "kw-full": .isFull
        case "kw-load": .neverAnswers
        case "kw-err": .fails
        default: .answers
        }
    }

    @MainActor
    static func view(for id: String) -> AnyView? {
        guard ids.contains(id) else { return nil }
        let phase: SampleReleasePhase = id == "kw-lock" ? .review : .prepare
        let state = id == "kw-lock" ? inReview : writing
        var storePage = SampleStorePageServices(releaseState: state)
        storePage.storeSearch = lookups[id] ?? .none
        storePage.englishTexts = [.subtitle: KeywordsSampleData.subtitle]
        storePage.englishTexts[.keywords] = sentKeywords(for: id)
        if ["kw-uk", "kw-ukp", "kw-country"].contains(id) { storePage.missingLocales = [.englishUK] }
        storePage.opening = SampleStorePageServices.Opening { open($0, for: id) }
        var services = WorkspaceServices.debug
        services.storePage = storePage
        services.release = SampleReleaseServices(state: state)
        let queued = queuedKeywords(for: id)
        let scene = SuggestionsDebugScenes.with(.connected, DebugMainScene(
            services: services, section: .storePage, pendingChanges: queued.map(changes) ?? [], suggestions: suggestions(for: id),
            release: SampleReleaseData.store(phase), presentedSheet: queued == nil ? nil : .review
        ))
        guard UserDefaults.standard.bool(forKey: "AtlasDebugIncreaseContrast") else { return scene }
        return AnyView(scene.environment(\._colorSchemeContrast, .increased))
    }

    // MARK: - What each scene starts with

    /// The keywords App Store Connect has after the push.
    private static func sentKeywords(for id: String) -> String? {
        switch id {
        case "kw-done": KeywordsSampleData.swappedKeywords
        case "kw-adone", "kw-adonep": KeywordsSampleData.addedKeywords
        default: nil
        }
    }

    /// The keywords waiting in Review & Push, which opens on them.
    private static func queuedKeywords(for id: String) -> String? {
        switch id {
        case "kw-rp": KeywordsSampleData.swappedKeywords
        case "kw-rpa": KeywordsSampleData.addedKeywords
        default: nil
        }
    }

    private static func changes(_ keywords: String) -> [PendingChange] {
        var listing = StorePageSampleData.fetchedListing
        listing.edit(.keywords, in: .englishUS, to: keywords)
        return SampleStorePageContent.pendingChanges(for: listing)
    }

    @MainActor
    private static func suggestions(for id: String) -> FieldSuggestionStore {
        let store = FieldSuggestionStore()
        guard id == "kw-sug" || id == "kw-acc" else { return store }
        store.add(
            appID: DebugFixtures.AppID.lumen, target: .storePage(.englishUS, .keywords), value: KeywordsSampleData.swappedKeywords,
            reason: "Lumen has daily prompts, and none of your words says so.", source: .assistant(client: StorePageSampleData.assistantClient)
        )
        return store
    }

    /// Opens Check Words, and does what the scene shows done.
    @MainActor
    private static func open(_ model: StorePageViewModel, for id: String) {
        dismissBuiltIn(model)
        var place = WordsPlace(locale: .englishUS)
        switch id {
        case "kw-pub", "kw-ads", "kw-limit", "kw-lock": place.word = "mood"
        case "kw-nopop": place.word = "self care"
        case "kw-conn": place.sheet = .connect
        case "kw-uk", "kw-ukp": (place.country, place.word) = ("GB", "mood")
        case "kw-country": place.sheet = .country
        case "kw-add", "kw-addp": (place.sheet, place.trying) = (.tryWord, "prompts")
        case "kw-acc", "kw-added", "kw-addedp", "kw-done", "kw-adone", "kw-adonep": place.word = "prompts"
        default: break
        }
        model.openWords(place)
        let words = WordsViewModel(page: model, place: place)
        switch id {
        case "kw-acc":
            if let suggestion = words.suggestion { words.accept(suggestion) }
            dismissBuiltIn(model)
        case "kw-added", "kw-addedp":
            words.add("prompts")
            dismissBuiltIn(model)
        case "kw-done", "kw-adone", "kw-adonep": model.toast = ToastMessage(text: words.sentText(["prompts"]))
        default: break
        }
    }

    /// The built-in check has its own idea about these words (“journal” is
    /// in Lumen's name); the design shows only the assistant's.
    @MainActor
    static func dismissBuiltIn(_ model: StorePageViewModel) {
        guard let suggestion = model.shownSuggestion(.keywords, in: .englishUS, filter: .all), case .builtIn = suggestion.source else { return }
        let toast = model.toast
        model.dismissSuggestion(suggestion)
        model.toast = toast
    }
}
#endif
