//
//  StorePageViewModel.swift
//  Atlas
//

import Foundation
import Observation

/// The Store Page section's state: App Store Connect's texts for the chosen
/// version, with every pending change laid on top, and the views, sheets and
/// helpers that edit them.
///
/// The `ChangeQueue` is where edits live. Each edit rebuilds the matching
/// `PendingChange`s (`commit(_:)`); whenever the queue changes from outside
/// (Review & Push discarded or pushed something), `queueDidChange()`
/// rebuilds the listing from App Store Connect's values plus what's still
/// queued. So queued values survive navigation and relaunch, and
/// discarding one in review reverts the field.
@MainActor
@Observable
final class StorePageViewModel {
    /// Kept while other sections show, so the section hands it the icon
    /// that arrives after it was made (`takeIcon`).
    private(set) var app: StoreApp
    let services: any StorePageServices
    let queue: ChangeQueue
    let translation: TranslateMissingViewModel
    let inAppTexts: InAppTextsViewModel
    /// Field suggestions from the built-in checks and assistants.
    let suggestions: FieldSuggestionStore
    private let summaries: AppSummaryStore?
    private let push: PushController?

    // MARK: - Loaded state

    private(set) var content: StorePageContent?
    /// App Store Connect's values with pending changes and tags on top: what
    /// the grid and the editor show.
    private(set) var listing: StoreListing?
    private(set) var isLoading = false
    private(set) var errorMessage: String?
    /// Locales added with "Add Locale" that have nothing queued yet.
    private(set) var addedLocales: [StoreLocale] = []

    // MARK: - Navigation

    var mode: StorePageMode = .editor {
        didSet { modeDidChange() }
    }

    /// The locale the editor shows on its right.
    var editorLocale: StoreLocale?
    /// The field the editor scrolls to when it opens.
    var editorFocus: ListingField?
    var sheet: StorePageSheet?
    var isImporterPresented = false
    var exportFormat: ListingTransferFormat?
    /// "View Version 1.3" on the no-editable-version page: show the live
    /// version read-only (its app-level fields stay editable).
    var showsReadOnlyVersion = false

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

    private var selectedVersionID: String?
    /// A new version that waits in Review & Push, shown as the version
    /// being prepared: the version before it's texts under its placeholder
    /// IDs, so what's edited here waits with it and goes in once the push
    /// creates it. Nil while App Store Connect's own version shows.
    private(set) var queuedVersion: QueuedAppVersion?
    private var pendingIntent: WorkspaceIntent?
    /// The overview numbers last worked out here, to notice when they change.
    private var lastSummary: StorePageSummary?

    init(
        app: StoreApp,
        services: any StorePageServices,
        queue: ChangeQueue,
        suggestions: FieldSuggestionStore = FieldSuggestionStore(),
        summaries: AppSummaryStore? = nil,
        push: PushController? = nil
    ) {
        self.app = app
        self.services = services
        self.queue = queue
        self.suggestions = suggestions
        self.summaries = summaries
        self.push = push
        translation = TranslateMissingViewModel(translator: services.translator)
        inAppTexts = InAppTextsViewModel(app: app, services: services, queue: queue)
        translation.currentListing = { [weak self] in self?.listing }
    }

    /// The app's icon once it's known: models made (or read ahead) before
    /// the icons arrived would otherwise draw its letter for good.
    func takeIcon(_ icon: AppIcon?) {
        guard let icon, app.icon != icon else { return }
        app.icon = icon
    }

    // MARK: - Loading

    /// Fetches the chosen version (the editable one by default, else a new
    /// one waiting in Review & Push). A failure keeps whatever was shown,
    /// says why, and goes to the workspace banner when it's the connection
    /// or the rate limit.
    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let queued = QueuedAppVersion.all(for: app.id, in: queue)
            if let id = selectedVersionID, StorePageVersion.isQueued(id: id), !queued.contains(where: { $0.versionToken == id }) {
                // The new version it showed was discarded or pushed.
                selectedVersionID = nil
                showsReadOnlyVersion = false
            }
            let picked = queued.first { $0.versionToken == selectedVersionID }
            var loaded = try await services.content(for: app, versionID: picked == nil ? selectedVersionID : nil)
            let shown = picked ?? (selectedVersionID == nil ? Self.queuedVersion(among: queued, for: loaded) : nil)
            if let shown {
                if let base = shown.baseVersionID(among: loaded.versions), base != loaded.version.id {
                    loaded = try await services.content(for: app, versionID: base)
                }
                loaded = shown.storePageContent(from: loaded)
            }
            // The others stay in the version picker.
            let listed = Set(loaded.versions.map(\.id))
            loaded.versions = queued.filter { !listed.contains($0.versionToken) }.map(\.storePageVersion) + loaded.versions
            queuedVersion = shown
            content = loaded
            errorMessage = nil
            rebuild()
            replaceStaleCreations()
            refreshSummaryIfNeeded()
            if mode == .inAppTexts { await inAppTexts.load(listing: listing, force: true) }
            performPendingIntent()
        } catch {
            errorMessage = StorePageErrorReporter.report(error, to: push)
        }
    }

    /// The new version the Store Page opens on: none while App Store
    /// Connect has a version being prepared; else the one queued for the
    /// shown version's platform, or the first.
    static func queuedVersion(among queued: [QueuedAppVersion], for content: StorePageContent) -> QueuedAppVersion? {
        guard content.editableVersion == nil else { return nil }
        return queued.first { $0.platform == content.version.platform } ?? queued.first
    }

    /// Picks another version in the context bar.
    func selectVersion(_ id: StorePageVersion.ID) async {
        guard id != content?.version.id else { return }
        selectedVersionID = id
        showsReadOnlyVersion = true
        await load()
    }

    var isLoaded: Bool { content != nil }

    /// Settings → Suggestions → "Words repeated between name, subtitle and
    /// keywords": the built-in keywords check.
    var checksRepeatedWords = true {
        didSet { if checksRepeatedWords != oldValue { refreshSuggestions() } }
    }

    private func modeDidChange() {
        if mode == .editor, editorLocale == nil { editorLocale = defaultEditorLocale }
    }

    // MARK: - Queue

    /// The builder for the loaded version's changes. The project's
    /// languages the App Store doesn't have are its new pages.
    var changeBuilder: ListingChangeBuilder? {
        content.map { content in
            var builder = ListingChangeBuilder(appID: app.id, ids: content.ids, versionString: content.version.versionString)
            builder.platformTitle = content.version.otherPlatformTitle
            builder.newPages = projectLocalesNotOnStore
            return builder
        }
    }

    /// The queue changed: rebuild what's shown from App Store Connect's
    /// values plus what's still queued.
    func queueDidChange() {
        if needsReloadForQueuedVersions {
            Task { await load() }
        } else {
            rebuild()
        }
        inAppTexts.queueDidChange()
    }

    /// A new version was queued, renumbered, discarded or pushed since the
    /// page loaded: the version shown and the picker change with it.
    private var needsReloadForQueuedVersions: Bool {
        guard let content, !isLoading else { return false }
        let queued = QueuedAppVersion.all(for: app.id, in: queue)
        let listed = Set(content.versions.map(\.id).filter(StorePageVersion.isQueued(id:)))
        if listed != Set(queued.map(\.versionToken)) { return true }
        if let queuedVersion { return !queued.contains(queuedVersion) }
        return false
    }

    /// Rebuilds `listing` from `content`, the queue and the stored tags.
    func rebuild() {
        guard let content, let builder = changeBuilder else { return }
        let tags = MachineTranslationScope.tags(in: services.machineTranslations, appID: app.id, ids: content.ids)
        var rebuilt = content.listing(machineTranslated: tags, addedLocales: addedLocales)
        builder.apply(queue.changes(for: app.id, section: .storePage), to: &rebuilt, machineTranslated: tags)
        listing = rebuilt
        if let locale = editorLocale, !rebuilt.contains(locale), !isPendingLanguage(locale) { editorLocale = defaultEditorLocale }
        if mode == .editor, editorLocale == nil { editorLocale = defaultEditorLocale }
        saveTags()
        refreshSuggestions()
    }

    /// A queued new locale App Store Connect has by now goes back to review
    /// as edits of the localization that's there, so pushing it isn't
    /// refused as a duplicate and review shows what the texts replace.
    private func replaceStaleCreations() {
        guard let builder = changeBuilder, let listing,
              !builder.replaceStaleCreations(in: queue, listing: listing).isEmpty else { return }
        rebuild()
    }

    /// Shows an edited listing and brings the queue in line with it: new and
    /// changed fields are upserted, fields back at App Store Connect's value
    /// are discarded.
    func commit(_ edited: StoreListing) {
        guard let builder = changeBuilder else { return }
        listing = edited
        // A new version's texts wait with it in Review & Push.
        let desired = builder.changes(for: edited).map { queuedVersion?.tie($0) ?? $0 }
        let existing = queue.changes(for: app.id, section: .storePage).filter(builder.owns)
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
        saveTags()
        refreshSuggestions()
    }

    /// Writes the listing's machine-translation tags, and refreshes the
    /// summary when that changes what App Store Connect's texts count as.
    private func saveTags() {
        guard let content, let listing else { return }
        let store = services.machineTranslations
        var changed = false
        for level in [ListingFieldLevel.app, .version] {
            let scope = MachineTranslationScope.scope(for: level, ids: content.ids)
            let tags = listing.machineTranslationTags(at: level)
            if store.tags(appID: app.id, scope: scope) != tags {
                store.setTags(tags, appID: app.id, scope: scope)
                changed = true
            }
        }
        if changed { refreshSummaryIfNeeded() }
    }

    /// Tells the overview and sidebar when their numbers changed: after a
    /// reload brought different texts, or tags changed what App Store
    /// Connect's texts count as. Only for the version the summary is about.
    private func refreshSummaryIfNeeded() {
        // A new version waiting in Review & Push isn't App Store Connect's yet.
        guard queuedVersion == nil, let content else { return }
        let hasEditable = content.versions.contains { $0.isEditable && !$0.isQueued }
        guard !hasEditable || content.version.isEditable else { return }
        let tags = MachineTranslationScope.tags(in: services.machineTranslations, appID: app.id, ids: content.ids)
        let summary = content.summary(machineTranslated: tags)
        defer { lastSummary = summary }
        guard let lastSummary, lastSummary != summary, let summaries else { return }
        summaries.invalidate(app.id)
        Task { [app] in await summaries.load(app) }
    }

    // MARK: - Intents

    /// The intents this section takes; the rest belong to other sections.
    static func handles(_ intent: WorkspaceIntent) -> Bool {
        switch intent {
        case .translateMissing, .findAndReplace, .importTranslations, .newVersion, .search, .showLanguage, .showInAppTexts: true
        case let .reviewFieldSuggestions(area), let .askForSuggestions(area): area == .storePage
        case .reviewSuggestions, .applyRecommendedPrices, .showResults, .editPriceSchedule, .showPrices, .openAppInformationPage,
             .reviewPageSuggestions, .showScreenshots, .showScreenshotsLanguage, .showTerritoryPrice, .showRetention, .newRetentionMessage, .replyToAllReviews,
             .showInAppEvents, .showInAppEventDates, .showProductPage, .makePageScreenshots, .pageAction, .autopilot: false
        }
    }

    /// Handles an intent now, or once the store page has loaded.
    func handle(_ intent: WorkspaceIntent) {
        pendingIntent = intent
        if isLoaded { performPendingIntent() }
    }

    private func performPendingIntent() {
        guard let intent = pendingIntent else { return }
        pendingIntent = nil
        switch intent {
        case .translateMissing: presentTranslate()
        case .findAndReplace, .search: presentFindReplace()
        case .importTranslations: isImporterPresented = true
        case .newVersion where canCreateVersion: openNewVersion()
        case .newVersion: break
        case .reviewFieldSuggestions: openSuggestions()
        case .askForSuggestions:
            openSuggestions()
            requestsAsk = true
        case let .showLanguage(code):
            if let locale = listing?.locales.first(where: { $0.code == code }) { openEditor(locale) }
        case .showInAppTexts: mode = .inAppTexts
        case .reviewSuggestions, .applyRecommendedPrices, .showResults, .editPriceSchedule, .showPrices, .openAppInformationPage,
             .reviewPageSuggestions, .showScreenshots, .showScreenshotsLanguage, .showTerritoryPrice, .showRetention, .newRetentionMessage, .replyToAllReviews,
             .showInAppEvents, .showInAppEventDates, .showProductPage, .makePageScreenshots, .pageAction, .autopilot: break
        }
    }

    // MARK: - Reading

    /// The first language the editor shows: the page's primary one.
    var defaultEditorLocale: StoreLocale? { listing?.primaryLocale }

    /// No editable version exists and the person hasn't asked to see the
    /// live one: the "No version to edit" page.
    var showsNoVersionPage: Bool {
        guard let content else { return false }
        return content.editableVersion == nil && !showsReadOnlyVersion
    }

    /// The version to explain on that page instead of offering a new one:
    /// it's with App Review, or approved and not out yet.
    var lockedVersion: StorePageVersion? {
        queuedNewVersions.isEmpty ? content?.lockedVersion : nil
    }

    /// Version-level fields can be edited (the version isn't live or in review).
    var isVersionEditable: Bool { content?.version.isEditable ?? false }

    var coverage: ListingCoverageGrid? { listing?.coverage }

    /// "10 of 39 locales · 11 missing · 1 over the limit · …".
    var summaryLine: String { coverage?.summary.line ?? "" }

    func value(_ field: ListingField, in locale: StoreLocale) -> String {
        listing?.value(field, in: locale) ?? ""
    }

    func draft(_ field: ListingField, in locale: StoreLocale) -> ListingFieldDraft {
        listing?.draft(field, in: locale) ?? ListingFieldDraft()
    }

    func canEdit(_ field: ListingField) -> Bool {
        listing?.canEdit(field) ?? false
    }

    /// Over the limit, an invalid URL, empty or fine.
    func validation(of field: ListingField, in locale: StoreLocale) -> ListingFieldValidation {
        listing?.validation(of: field, in: locale) ?? .empty
    }

    /// What App Review would reject in the field's text: a warning, not a
    /// block, since the person may know better (an approved Android
    /// companion, an app in the Kids Category).
    func guidelineIssues(_ field: ListingField, in locale: StoreLocale) -> [StoreTextGuidelineIssue] {
        StoreTextGuidelineCheck.issues(in: value(field, in: locale), for: field)
    }

    // MARK: - Locales

    /// "Add Locale": the locale shows empty in the grid and opens in the
    /// editor. Nothing is created in App Store Connect until a field of it
    /// is pushed, except for a language the app's project has: its page is
    /// created when you push (`addLanguages`).
    func addLocale(_ locale: StoreLocale) {
        if projectLocalesNotOnStore.contains(locale), listing?.contains(locale) != true {
            addLanguages([locale], toast: nil)
            openEditor(locale)
            return
        }
        if listing?.contains(locale) != true, !addedLocales.contains(locale) { addedLocales.append(locale) }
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

    /// Opens the editor on a locale, scrolled to `field`.
    func openEditor(_ locale: StoreLocale, field: ListingField? = nil) {
        editorLocale = locale
        editorFocus = field
        mode = .editor
    }
}
