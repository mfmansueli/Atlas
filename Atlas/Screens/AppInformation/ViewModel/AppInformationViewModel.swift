//
//  AppInformationViewModel.swift
//  Atlas
//

import Foundation
import Observation

/// The App Information section's state: App Store Connect's values for the
/// app and the next version, with every pending change laid on top, and the
/// edits that queue new ones. A next version App Store Connect doesn't have
/// yet starts from the live one's values (`queuedVersion`), and its first
/// change starts it, as on the Store Page (`StoreVersionStore`). App Review
/// details don't need one: until it's started they're those of the version
/// on the App Store (`+Review`).
///
/// The `ChangeQueue` is where edits live. Every edit builds the field's
/// `PendingChange` (`AppInformationChangeBuilder`) and upserts it, or
/// discards it when the value is back at App Store Connect's. The pages
/// read their values through the builder from the content plus the queue,
/// so discarding a change in Review & Push reverts the page, and queued
/// values survive navigation and relaunch. Each page's edits are in
/// `AppInformationViewModel+<Page>.swift`.
@MainActor
@Observable
final class AppInformationViewModel {
    let app: StoreApp
    let services: any AppInformationServices
    let queue: ChangeQueue
    /// Field suggestions for General and App Review, from the built-in
    /// checks and assistants.
    let suggestions: FieldSuggestionStore
    /// Every page's versions.
    let versions: StoreVersionStore
    @ObservationIgnored var now: () -> Date = { .now }
    private let summaries: AppSummaryStore?
    private let push: PushController?

    // MARK: - Loaded state

    /// What the pages show: the next version's values.
    private(set) var content: AppInformationContent?
    /// The same as App Store Connect has it.
    private(set) var loaded: AppInformationContent?
    /// The next version, while it's shown and App Store Connect doesn't
    /// have it: its changes wait with it in Review & Push.
    private(set) var queuedVersion: QueuedAppVersion?
    private(set) var isLoading = false
    private(set) var errorMessage: String?
    private(set) var accessibility: LoadState<AccessibilityContent> = .idle
    /// The status, Apple's code and the request of a failed accessibility
    /// load.
    private(set) var accessibilityErrorLine: String?
    /// Where the app is sold and what Apple finds missing there, for App
    /// Compliance. It loads on its own, like Accessibility.
    private(set) var compliance: LoadState<ComplianceContent> = .idle
    /// The status, Apple's code and the request of a failed compliance
    /// load.
    private(set) var complianceErrorLine: String?
    /// The labels Apple gave the app. They load on their own, like
    /// Accessibility, and no version changes them.
    private(set) var tags: LoadState<AppTagsContent> = .idle
    /// The status, Apple's code and the request of a failed tags load.
    private(set) var tagsErrorLine: String?
    /// The app's license agreement and the countries App Store Connect has,
    /// read once General shows (`+LicenseAgreement`).
    var licenseAgreement: LoadState<LicenseAgreementState> = .idle
    /// The status, Apple's code and the request of a failed license
    /// agreement load.
    var licenseAgreementErrorLine: String?
    /// Choose Countries… for your own agreement is open.
    var choosesLicenseCountries = false
    /// "Use Apple's standard agreement?" is open.
    var confirmsStandardAgreement = false
    /// Why the chosen encryption document can't go.
    var encryptionDocumentProblem: String?
    /// The chosen encryption document is being copied.
    var isAddingEncryptionDocument = false
    @ObservationIgnored var encryptionDocumentFolder = ReviewerFileFolder.encryptionDocuments
    /// What's kept on this Mac: the override's reason, export answers,
    /// assistants' evidence. Read from the store every time, so evidence an
    /// assistant sends over MCP shows up, and an edit here never writes back
    /// an older copy over it.
    var notes: AppInformationNotes {
        get { services.notes.notes(for: app.id) }
        set { services.notes.setNotes(newValue, for: app.id) }
    }

    /// The App Privacy page.
    let privacy: AppPrivacyViewModel

    // MARK: - Navigation

    var page: AppInformationPage = .general
    /// The accessibility editor sheet, while it's open.
    var editor: AccessibilityEditorDraft?
    /// The editor's line after Copy from iPhone.
    var editorMessage: String?
    /// Said after an action, e.g. "Saved. It’s waiting in Review & Push…".
    var toast: String?
    /// The question whose evidence popover is open.
    var evidenceQuestion: AgeRatingQuestion?
    var showsExportEvidence = false
    /// App Compliance: the trader details are being edited.
    var isEditingTrader = false
    /// The team's name as its certificates give it, for the prepared
    /// trader details; nil when it isn't known.
    var sellerName: String?
    var isPasswordVisible = false
    /// App Review's files for the reviewer, read once that page shows
    /// (`+ReviewerFiles`).
    var reviewerFiles: LoadState<[ReviewerFile]> = .idle
    /// Why the files just chosen weren't added.
    var reviewerFileProblem: String?
    /// Files are being copied into Atlas's folder.
    var isAddingReviewerFiles = false
    @ObservationIgnored var reviewerFileFolder = ReviewerFileFolder.shared
    /// The App Review details `reviewerFiles` are of.
    @ObservationIgnored var reviewerFilesReadFor: String?

    // MARK: - Suggestions

    /// The suggestion bar's source filter.
    var suggestionFilter: SuggestionSourceFilter = .all
    /// "Only fields with suggestions or changes".
    var showsOnlySuggestedFields = false
    /// "Not Now" on the card offering to set up an assistant.
    var hidesAssistantCTA = false
    /// The Assistant button's Ask for Suggestions…: the bar asks once shown.
    var requestsAsk = false
    /// The field "Use and Edit" filled, for the page to focus.
    var focusRequest: AppInformationSuggestionField?
    /// The device Accessibility's suggestions are shown for.
    var accessibilitySuggestionFamily: DeviceFamily = .iPhone
    /// What a suggestion action did, with Undo. `toast` stays the page's
    /// plain message.
    var suggestionToast: ToastMessage?
    /// "Accept suggestions on every App Information page".
    var isAcceptAllPresented = false
    /// What the toast's Undo puts back.
    var suggestionUndo: AppInformationSuggestionUndo?
    /// The window's, so Accept All is one step of Edit → Undo.
    weak var undoManager: UndoManager?
    /// The version before the shown one's App Review details, for the
    /// built-in contact suggestions.
    var previousReview: AppInformationBuiltInSuggestions.PreviousReview?

    /// The platform picked in the menu, for an app on several; nil is the
    /// one of App Store Connect's preferred version.
    private var pickedPlatform: String?

    init(
        app: StoreApp,
        services: any AppInformationServices,
        queue: ChangeQueue,
        versions: StoreVersionStore? = nil,
        suggestions: FieldSuggestionStore = FieldSuggestionStore(),
        summaries: AppSummaryStore? = nil,
        push: PushController? = nil
    ) {
        self.app = app
        self.services = services
        self.queue = queue
        self.versions = versions ?? StoreVersionStore(queue: queue)
        self.suggestions = suggestions
        self.summaries = summaries
        self.push = push
        privacy = AppPrivacyViewModel(app: app, services: services, queue: queue)
        privacy.owner = self
    }

    // MARK: - Loading

    /// Loads the pages and, at the same time, what doesn't need them: the
    /// accessibility declarations, where the app is sold for App Compliance
    /// and the privacy URLs if App Privacy showed them. Each fails on its
    /// own.
    func load() async {
        async let pages: Void = loadPages()
        async let accessibility: Void = loadAccessibility()
        async let compliance: Void = loadCompliance()
        async let urls: Void = privacy.reloadURLsIfLoaded()
        _ = await (pages, accessibility, compliance, urls)
    }

    /// The pages, then what needs to know which app info and version they
    /// show: Apple's tags, and the license agreement and the reviewer's
    /// files if their pages showed them.
    private func loadPages() async {
        await loadContent()
        await loadTags()
        if licenseAgreement.isSettled { await loadLicenseAgreement() }
        if reviewerFiles.value != nil { await loadReviewerFiles() }
    }

    /// Fetches General, Age Rating, App Review and Export Compliance for the
    /// chosen version. A failure keeps what was shown and says why.
    func loadContent() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let previous = loaded
            let read = try await services.content(for: app, versionID: pickedVersionID)
            // Every page hears of these versions, and what's written here
            // goes to App Store Connect's next one when there's one now.
            versions.note(read, for: app.id)
            loaded = read
            showVersion()
            retargetAgeRatingChanges()
            errorMessage = nil
            refreshSummaryIfNeeded(after: previous)
            previousReview = await services.previousReview(for: app, content: read)
            refreshSuggestions()
        } catch {
            errorMessage = AppInformationErrorReporter.message(for: error)
        }
    }

    /// Fetches the accessibility declarations; Try Again calls it too.
    func loadAccessibility() async {
        if accessibility.value == nil { accessibility = .loading }
        do {
            accessibility = try await .loaded(services.accessibility(for: app))
            accessibilityErrorLine = nil
            refreshSuggestions()
        } catch {
            accessibility = .failed(String(localized: "Couldn’t load accessibility declarations."))
            accessibilityErrorLine = AppInformationErrorReporter.requestLine(for: error, request: "/v1/apps/\(app.id)/accessibilityDeclarations")
        }
    }

    /// Fetches the app's countries and regions with Apple's statuses; Try
    /// Again calls it too. What was read stays when a reload fails.
    func loadCompliance() async {
        if compliance.value == nil { compliance = .loading }
        do {
            compliance = try await .loaded(services.compliance(for: app))
            complianceErrorLine = nil
        } catch {
            complianceErrorLine = AppInformationErrorReporter.requestLine(for: error, request: "/v1/apps/\(app.id)/appAvailabilityV2")
            if compliance.value == nil { compliance = .failed(String(localized: "Couldn’t read where the app is sold.")) }
        }
    }

    /// Fetches the app's tags; Try Again calls it too. What was read stays
    /// when a reload fails.
    func loadTags() async {
        if tags.value == nil { tags = .loading }
        do {
            let read = try await services.appTags(for: app, appInfoID: loaded?.ids.appInfoID)
            tags = .loaded(read)
            tagsErrorLine = nil
            queue.noteAppTags(read.tags, for: app.id)
            refreshSuggestions()
        } catch {
            tagsErrorLine = AppInformationErrorReporter.requestLine(for: error, request: AppTagListRequest.path(appID: app.id))
            if tags.value == nil {
                tags = .failed(String(localized: "Couldn’t load the tags.", comment: "kind:error · App Tags page"))
            }
        }
    }

    /// Whether the app sells subscriptions or in-app purchases, from the
    /// overview's numbers; nil until they have loaded.
    var sellsInApp: Bool? {
        summaries?.pricing[app.id]?.value.map { $0.subscriptionCount + $0.inAppPurchaseCount > 0 }
    }

    /// Whether the app sells subscriptions, from the same numbers; nil until
    /// they have loaded.
    var sellsSubscriptions: Bool? {
        summaries?.pricing[app.id]?.value.map { $0.subscriptionCount > 0 }
    }

    /// Another platform's versions, for an app on several. Which of the two
    /// versions shows isn't a choice: the pages write the next one.
    func selectPlatform(_ platform: String) async {
        guard platform != versionContext?.platform else { return }
        pickedPlatform = platform
        await loadContent()
    }

    /// One per platform, for the menu.
    var versionContexts: [StoreVersionContext] { versions.contexts(for: app.id) }

    /// The version to read: the picked platform's next one, else the one on
    /// the App Store. Nil lets App Store Connect's preferred one decide.
    private var pickedVersionID: StorePageVersion.ID? {
        guard let pickedPlatform, let context = versions.context(for: app.id, platform: pickedPlatform) else { return nil }
        return (context.next.apple ?? context.live)?.id
    }

    // MARK: - The next version

    /// The app's versions on the shown platform; nil until it has loaded.
    var versionContext: StoreVersionContext? {
        loaded.flatMap { versions.context(for: app.id, platform: $0.version?.platformOrIOS) }
    }

    /// The next version while App Store Connect doesn't have it, started or
    /// not.
    var localNextVersion: QueuedAppVersion? { versionContext?.next.local }

    /// The versions or their states changed somewhere else (the Store Page,
    /// the release card, the queue): the pages follow, reading again only
    /// when App Store Connect has a next version they don't.
    func versionsDidChange() {
        guard !isLoading, let loaded, let context = versionContext else { return }
        if let version = context.next.apple ?? context.live, version.id != loaded.version?.id {
            Task { await loadContent() }
        } else {
            showVersion()
            refreshSuggestions()
        }
    }

    /// Works out what the pages show: App Store Connect's values with the
    /// version's newest state, or a next version it doesn't have yet.
    private func showVersion() {
        guard var shown = loaded else { return }
        queuedVersion = nil
        if let context = versionContext {
            if let version = [context.live, context.next.apple].compactMap(\.self).first(where: { $0.id == shown.version?.id }), version != shown.version {
                shown.version = version
                shown.versions = shown.versions.map { $0.id == version.id ? version : $0 }
                shown.appInfoState = context.appInfoState ?? shown.appInfoState
            }
            if let next = context.next.local {
                queuedVersion = next
                // The age rating can be saved right away, in the app info
                // App Store Connect has.
                shown = next.appInformationContent(from: shown, keepsAgeRating: true, keepsReview: !context.isNextStarted)
            }
        }
        if content != shown { content = shown }
        carryReviewIntoDraft()
    }

    var isLoaded: Bool { content != nil }

    /// Answers App Store Connect took outside Review & Push: the page shows
    /// them as saved, and History keeps them.
    func didSaveAgeRating(_ answers: [AgeRatingQuestion: AgeRatingAnswer]) {
        for (question, answer) in answers {
            loaded?.ageRating.answers[question] = answer
            loaded?.ageRating.apiValues[question.apiKey] = answer.apiValue
        }
        showVersion()
        summaries?.didAnswerAgeRating(Set(answers.keys), for: app.id)
        push?.history.add(DirectWriteRecord.ageRating(appID: app.id, appName: app.name, answers: answers))
        refreshSuggestions()
    }

    // MARK: - Queue

    /// The builder for this app and the shown version. Accessibility only
    /// needs the app, so it works before the rest has loaded.
    var builder: AppInformationChangeBuilder {
        AppInformationChangeBuilder(
            appID: app.id,
            ids: content?.ids ?? AppInformationResourceIDs(appID: app.id, appInfoID: ""),
            versionString: content?.version?.versionString
        )
    }

    /// This app's queued App Information changes, with those that wait for
    /// the next version.
    var changes: [PendingChange] {
        let prefix = AppInformationChangeBuilder.idPrefix(appID: app.id)
        return queue.changes(for: app.id).filter { $0.section == .appInformation || $0.id.hasPrefix(prefix) }
    }

    /// `change` as it's queued: waiting with the next version when it writes
    /// into one App Store Connect doesn't have. Content rights do too, since
    /// they change only with a new version.
    private func queueable(_ change: PendingChange) -> PendingChange {
        guard let next = localNextVersion else { return change }
        let isContentRights = change.id == builder.changeID(.general, AppInformationChangeBuilder.GeneralKey.contentRights)
        return next.tie(change, always: isContentRights)
    }

    /// Queues `change`, or discards the change at `id` when there's
    /// nothing to push any more. The first change of a next version starts
    /// it. Your edit on the page replaces an
    /// assistant's proposal for the same field, and keeps a publish switch
    /// you already flipped in review.
    func apply(_ change: PendingChange?, id: String) {
        guard var change = change.map(queueable) else {
            queue.discard(id: id)
            refreshSuggestions()
            return
        }
        if let next = localNextVersion, next.isTied(change) {
            versions.startNextVersion(for: app.id, platform: next.platform)
        }
        if let old = queue.change(id: change.id) {
            change.createdAt = old.createdAt
            if change.newValue == old.newValue { change.remoteConflict = old.remoteConflict }
            if let wasOn = old.option?.isOn, change.option?.isEnabled == true { change.option?.isOn = wasOn }
            guard change != old else { return }
            if old.source.isAssistant, !change.source.isAssistant { queue.discard(id: old.id) }
        }
        queue.upsert(change)
        refreshSuggestions()
    }

    /// Tells the overview and sidebar when a reload brought a different
    /// rating or App Review state than they show.
    private func refreshSummaryIfNeeded(after previous: AppInformationContent?) {
        guard let previous, let content, let summaries else { return }
        let changed = previous.ageRating.currentRating != content.ageRating.currentRating
            || previous.ageRating.unanswered != content.ageRating.unanswered
            || previous.review.isComplete != content.review.isComplete
        guard changed else { return }
        summaries.invalidate(app.id)
        Task { [app] in await summaries.load(app) }
    }
}
