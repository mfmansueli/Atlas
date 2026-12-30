//
//  StorePageViewModel.swift
//  Atlas
//

import Foundation
import Observation

/// The Store Page section's state: the version on the App Store and the
/// next one, each with App Store Connect's texts and every pending change
/// laid on top, and the views, sheets and helpers that edit them.
///
/// Which version is which, where the next one is and what can change come
/// from `StoreVersionStore` (`context`); nothing here works out a number
/// or a state. `content` and `listing` are the shown tab's; suggestions,
/// translations, new languages, Fill, Find and Import always write to the
/// next version (`nextListing`), and starting to write starts it.
///
/// The `ChangeQueue` is where edits live. Each edit rebuilds the matching
/// `PendingChange`s (`commit(_:on:)`); whenever the queue changes from
/// outside (Review & Push discarded or pushed something),
/// `queueDidChange()` rebuilds both listings from App Store Connect's values
/// plus what's still queued. So queued values survive navigation and
/// relaunch, and discarding one in review reverts the field.
@MainActor
@Observable
final class StorePageViewModel {
    /// Kept while other sections show, so the section hands it the icon
    /// that arrives after it was made (`takeIcon`).
    private(set) var app: StoreApp
    let services: any StorePageServices
    let queue: ChangeQueue
    /// Every page's versions.
    let versions: StoreVersionStore
    let translation: TranslateMissingViewModel
    let inAppTexts: InAppTextsViewModel
    /// Field suggestions from the built-in checks and assistants.
    let suggestions: FieldSuggestionStore
    private let summaries: AppSummaryStore?

    // MARK: - Loaded state

    /// Both versions as App Store Connect has them.
    private(set) var pages: StorePages?
    /// "On the App Store"; nil before the first version is out.
    private(set) var live: StorePageEdition?
    /// "Next Version": App Store Connect's, the one written here, or the
    /// one the first change would start.
    private(set) var next: StorePageEdition?
    private(set) var isLoading = false
    private(set) var errorMessage: String?
    /// Locales added with "Add Locale" that have nothing queued yet.
    private(set) var addedLocales: [StoreLocale] = []

    // MARK: - Navigation

    /// The tab shown, among those the context offers (`tab`).
    private var pickedTab = StoreVersionTab.next
    /// The stage the tab was last decided for.
    private var shownStage: StoreVersionStage?
    /// The platform picked, for an app on several; nil opens on the usual
    /// one.
    private var pickedPlatform: String?

    var mode: StorePageMode = .editor {
        didSet { modeDidChange() }
    }

    /// The locale the editor shows on its right. The same on both tabs.
    var editorLocale: StoreLocale?
    /// The field the editor scrolls to when it opens.
    var editorFocus: ListingField?
    /// Check Words, open over the page; nil shows the texts. Going to any
    /// of the page's views closes it.
    var words: WordsPlace?
    var sheet: StorePageSheet?
    var isImporterPresented = false
    var exportFormat: ListingTransferFormat?

    // MARK: - Sheets

    /// Find and Replace's fields.
    var findQuery = FindReplaceQuery(find: "", replacement: "")
    /// The import sheet's diff, once a file was read.
    var importPreview: ListingImportPreview?
    /// Why the chosen file couldn't be read at all.
    var importError: String?
    /// Something to say after an action, e.g. "3 fields copied".
    var notice: String?

    // MARK: - Suggestions

    /// The suggestion bar's source filter.
    var suggestionFilter: SuggestionSourceFilter = .all
    /// "Only fields with suggestions or changes".
    var showsOnlySuggestedFields = false
    /// "Not Now" on the card offering to set up an assistant.
    var hidesAssistantCTA = false
    /// The Assistant button's Ask for Suggestions…: the bar asks once shown.
    var requestsAsk = false
    /// The field "Use and Edit" filled, for the editor to focus.
    var focusRequest: ListingFieldKey?
    /// What a suggestion action did, with Undo.
    var toast: ToastMessage?
    /// What the toast's Undo puts back.
    var suggestionUndo: StorePageSuggestionUndo?
    /// The suggestion Use Natural Version changed and the toast that says
    /// so, whose Undo puts the assistant's text back (board 77).
    var naturalVersionUndo: (toastID: ToastMessage.ID, suggestionID: FieldSuggestion.ID)?
    /// The window's, so Accept All is one step of Edit → Undo.
    weak var undoManager: UndoManager?

    // MARK: - New languages

    /// The languages sheet's checkboxes: the project's languages to add.
    var languageSelection: Set<StoreLocale> = []
    /// What the toast's Undo takes back after adding languages.
    var addedLanguagesUndo: [StoreLocale]?

    /// An intent that came before the page had loaded.
    var pendingIntent: WorkspaceIntent?
    /// The overview numbers last worked out here, to notice when they change.
    private var lastSummary: StorePageSummary?

    init(
        app: StoreApp,
        services: any StorePageServices,
        queue: ChangeQueue,
        versions: StoreVersionStore? = nil,
        suggestions: FieldSuggestionStore = FieldSuggestionStore(),
        summaries: AppSummaryStore? = nil
    ) {
        self.app = app
        self.services = services
        self.queue = queue
        self.versions = versions ?? StoreVersionStore(queue: queue)
        self.suggestions = suggestions
        self.summaries = summaries
        translation = TranslateMissingViewModel(translator: services.translator)
        inAppTexts = InAppTextsViewModel(app: app, services: services, queue: queue)
        translation.currentListing = { [weak self] in self?.nextListing }
    }

    /// The app's icon once it's known: models made (or read ahead) before
    /// the icons arrived would otherwise draw its letter for good.
    func takeIcon(_ icon: AppIcon?) {
        guard let icon, app.icon != icon else { return }
        app.icon = icon
    }

    // MARK: - Loading

    /// Reads both versions. A failure keeps whatever was shown and says why
    /// on the page.
    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let loaded = try await services.pages(for: app, platform: pickedPlatform)
            // Every page hears of these versions, and what's written here
            // goes to App Store Connect's next one when there's one now.
            versions.note(loaded, for: app.id)
            pages = loaded
            errorMessage = nil
            rebuild()
            replaceStaleCreations()
            refreshSummaryIfNeeded()
            if mode == .inAppTexts { await inAppTexts.load(listing: nextListing, force: true) }
            performPendingIntent()
        } catch {
            errorMessage = StorePageErrorReporter.message(for: error)
        }
    }

    var isLoaded: Bool { pages != nil }

    /// Settings → Suggestions → "Words repeated between name, subtitle and
    /// keywords": the built-in keywords check.
    var checksRepeatedWords = true {
        didSet { if checksRepeatedWords != oldValue { refreshSuggestions() } }
    }

    private func modeDidChange() {
        words = nil
        if mode == .editor, editorLocale == nil { editorLocale = defaultEditorLocale }
    }

    // MARK: - The two versions

    /// The app's versions on the shown platform; nil until it has loaded.
    var context: StoreVersionContext? {
        pages.flatMap { versions.context(for: app.id, platform: $0.platform) }
    }

    /// Which version shows. Kept while the person stays on the page, a
    /// reload included; `pageDidOpen()` decides it again. A first version
    /// has only Next Version.
    var tab: StoreVersionTab {
        get { context?.showsTabs == false ? .next : pickedTab }
        set { pickedTab = newValue }
    }

    /// The person came to the page: it opens on the version there's
    /// something to do in.
    func pageDidOpen() {
        guard let context else { return }
        pickedTab = context.openingTab
        shownStage = context.stage
        words = nil
    }

    /// Another platform's versions, for an app on several.
    func selectPlatform(_ platform: String) async {
        guard platform != pages?.platform else { return }
        pickedPlatform = platform
        shownStage = nil
        await load()
    }

    /// The versions or their states changed somewhere else (App
    /// Information, the release card): the page follows, reading again only
    /// when it's another version.
    func versionsDidChange() {
        guard !isLoading, let pages, let context else { return }
        if context.live?.id != pages.live?.version.id || context.next.apple?.id != pages.next?.version.id {
            Task { await load() }
        } else {
            rebuild()
        }
    }

    /// The first time, and when the next version went out or was given up
    /// while its tab showed, the context decides the tab.
    private func followStage(of context: StoreVersionContext) {
        if shownStage == nil || (shownStage != .notStarted && context.stage == .notStarted) {
            pickedTab = context.openingTab
        }
        shownStage = context.stage
    }

    // MARK: - Queue

    /// The builder for an edition's changes. The project's languages the
    /// App Store doesn't have are its new pages.
    func changeBuilder(for edition: StorePageEdition) -> ListingChangeBuilder {
        changeBuilder(for: edition.content, on: edition.tab)
    }

    private func changeBuilder(for content: StorePageContent, on tab: StoreVersionTab) -> ListingChangeBuilder {
        var builder = ListingChangeBuilder(appID: app.id, ids: content.ids, versionString: content.version.versionString)
        builder.platformTitle = content.version.otherPlatformTitle
        builder.isLive = tab == .live
        if tab == .next { builder.newPages = projectLocales(notIn: content.locales) }
        return builder
    }

    /// The queue changed: rebuild what's shown from App Store Connect's
    /// values plus what's still queued. A next version a push created is
    /// read from there.
    func queueDidChange() {
        if let pages, pages.next == nil, !queue.isPushing, !isLoading, queue.draft(for: app.id, platform: pages.platform)?.isCreated == true {
            Task { await load() }
        } else {
            rebuild()
        }
        inAppTexts.queueDidChange()
    }

    /// Rebuilds both editions from App Store Connect's values, the queue
    /// and the stored tags.
    func rebuild() {
        guard let pages, let context else { return }
        followStage(of: context)
        live = pages.live.map { edition(of: $0, on: .live, queued: nil) }
        if var content = pages.next {
            if let version = context.next.apple, version.id == content.version.id, version.state != content.version.state {
                content.version = version
                content.appInfoState = context.appInfoState
            }
            next = edition(of: content, on: .next, queued: nil)
        } else {
            next = context.next.local.flatMap { version in
                pages.live.map { edition(of: version.storePageContent(from: $0), on: .next, queued: version) }
            }
        }
        if let locale = editorLocale, nextListing?.contains(locale) != true, !isPendingLanguage(locale) { editorLocale = defaultEditorLocale }
        if mode == .editor, editorLocale == nil { editorLocale = defaultEditorLocale }
        saveTags()
        refreshSuggestions()
    }

    private func edition(of content: StorePageContent, on tab: StoreVersionTab, queued: QueuedAppVersion?) -> StorePageEdition {
        let tags = tags(for: content, queued: queued)
        var listing = content.listing(machineTranslated: tags, addedLocales: tab == .next ? addedLocales : [])
        let builder = changeBuilder(for: content, on: tab)
        let changes = queue.changes(for: app.id, section: .storePage).filter { isWritten($0, on: tab, by: builder) }
        builder.apply(changes, to: &listing, machineTranslated: tags)
        return StorePageEdition(tab: tab, content: content, listing: listing, queued: queued)
    }

    /// A queued new locale App Store Connect has by now goes back to review
    /// as edits of the localization that's there, so pushing it isn't
    /// refused as a duplicate and review shows what the texts replace.
    private func replaceStaleCreations() {
        guard let next, next.queued == nil,
              !changeBuilder(for: next).replaceStaleCreations(in: queue, listing: next.listing).isEmpty else { return }
        rebuild()
    }

    /// Shows an edited listing and brings the queue in line with it: new and
    /// changed fields are upserted, fields back at App Store Connect's value
    /// are discarded. The first change of a next version starts it. On the
    /// App Store only Promotional Text is written.
    func commit(_ edited: StoreListing, on tab: StoreVersionTab = .next) {
        guard var edition = tab == .live ? live : next else { return }
        edition.listing = edited
        let builder = changeBuilder(for: edition)
        let desired = builder.changes(for: edited).filter { isWritten($0, on: tab, by: builder) }.map { edition.queued?.tie($0) ?? $0 }
        if tab == .next, !desired.isEmpty { versions.startNextVersion(for: app.id, platform: pages?.platform) }
        let existing = queue.changes(for: app.id, section: .storePage).filter { builder.owns($0) && isWritten($0, on: tab, by: builder) }
        let desiredIDs = Set(desired.map(\.id))
        queue.discard(ids: existing.map(\.id).filter { !desiredIDs.contains($0) })
        let current = Dictionary(existing.map { ($0.id, $0) }) { first, _ in first }
        queue.upsert(contentsOf: desired.compactMap { change in
            guard let old = current[change.id] else { return change }
            var change = change
            change.createdAt = old.createdAt
            if change.newValue == old.newValue { change.remoteConflict = old.remoteConflict }
            return change == old ? nil : change
        })
        if tab == .live { live = edition } else { next = edition }
        saveTags()
        refreshSuggestions()
    }

    /// The live version's own change is its Promotional Text; the next
    /// version's are all its texts.
    private func isWritten(_ change: PendingChange, on tab: StoreVersionTab, by builder: ListingChangeBuilder) -> Bool {
        tab == .next || (builder.level(of: change) == .version && builder.keys(of: change)?.fields == [.promotionalText])
    }

    // MARK: - Machine translation

    /// The stored tags for a version's texts. One App Store Connect doesn't
    /// have starts with the live version's texts, so with their tags; one
    /// this Mac's push made keeps what was tagged here before.
    private func tags(for content: StorePageContent, queued: QueuedAppVersion?) -> [String: String] {
        let store = services.machineTranslations
        let own = MachineTranslationScope.tags(in: store, appID: app.id, ids: content.ids)
        guard !content.version.state.isLive else { return own }
        let base: ListingResourceIDs
        if queued != nil {
            guard let live = pages?.live else { return own }
            base = live.ids
        } else {
            let version = NewAppVersion(versionString: content.version.versionString, platform: content.version.platformOrIOS)
            base = QueuedAppVersion(appID: app.id, version: version).listingBuilder.ids
        }
        return MachineTranslationScope.tags(in: store, appID: app.id, ids: base).merging(own) { _, own in own }
    }

    /// Writes both listings' machine-translation tags, and refreshes the
    /// summary when that changes what App Store Connect's texts count as.
    private func saveTags() {
        var changed = false
        if let live {
            // The live version can share its app info with the next one,
            // whose tags include the pending texts'.
            let levels: [ListingFieldLevel] = live.content.ids.appInfoID == next?.content.ids.appInfoID ? [.version] : [.app, .version]
            for level in levels {
                changed = save(live.listing.machineTranslationTags(at: level), at: level, ids: live.content.ids) || changed
            }
        }
        if let next {
            for level in [ListingFieldLevel.app, .version] {
                var tags = next.listing.machineTranslationTags(at: level)
                // What it only takes over from the live version is tagged there.
                if next.queued != nil, let live {
                    let inherited = live.listing.machineTranslationTags(at: level)
                    tags = tags.filter { inherited[$0.key] != $0.value }
                }
                changed = save(tags, at: level, ids: next.content.ids) || changed
            }
        }
        if changed { refreshSummaryIfNeeded() }
    }

    private func save(_ tags: [String: String], at level: ListingFieldLevel, ids: ListingResourceIDs) -> Bool {
        let scope = MachineTranslationScope.scope(for: level, ids: ids)
        guard services.machineTranslations.tags(appID: app.id, scope: scope) != tags else { return false }
        services.machineTranslations.setTags(tags, appID: app.id, scope: scope)
        return true
    }

    /// Tells the overview and sidebar when their numbers changed: after a
    /// reload brought different texts, or tags changed what App Store
    /// Connect's texts count as. Their numbers are about App Store
    /// Connect's own version, never one only this Mac has.
    private func refreshSummaryIfNeeded() {
        guard let content = pages?.preferred else { return }
        let tags = MachineTranslationScope.tags(in: services.machineTranslations, appID: app.id, ids: content.ids)
        let summary = content.summary(machineTranslated: tags)
        defer { lastSummary = summary }
        guard let lastSummary, lastSummary != summary, let summaries else { return }
        summaries.invalidate(app.id)
        Task { [app] in await summaries.load(app) }
    }

    // MARK: - Locales

    /// "Add Locale": the locale shows empty in the grid and opens in the
    /// editor, in the next version. Nothing is created in App Store Connect
    /// until a field of it is pushed, except for a language the app's
    /// project has: its page is created when you push (`addLanguages`).
    func addLocale(_ locale: StoreLocale) {
        tab = .next
        if projectLocalesNotOnStore.contains(locale), nextListing?.contains(locale) != true {
            addLanguages([locale], toast: nil)
            openEditor(locale)
            return
        }
        if nextListing?.contains(locale) != true, !addedLocales.contains(locale) { addedLocales.append(locale) }
        rebuild()
        openEditor(locale)
    }

    /// Adds locales to what's shown even before anything of theirs is
    /// queued, so they stay through a rebuild.
    func keepAdded(_ locales: [StoreLocale]) {
        for locale in locales where !addedLocales.contains(locale) {
            addedLocales.append(locale)
        }
    }

    /// Forgets a locale added here.
    func forgetAdded(_ locale: StoreLocale) {
        addedLocales.removeAll { $0 == locale }
    }
}
