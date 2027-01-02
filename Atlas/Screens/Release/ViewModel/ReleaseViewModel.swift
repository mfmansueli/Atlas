//
//  ReleaseViewModel.swift
//  Atlas
//

import Foundation
import Observation

/// One app's version on its way to the App Store: what the Overview's
/// version card, the Submit sheet and the sidebar's footer show, and the
/// writes behind their buttons. Reading is cheap and kept; every write is
/// one the person asked for.
@MainActor
@Observable
final class ReleaseViewModel {
    let app: StoreApp
    let services: WorkspaceServices
    let store: ReleaseStore
    let queue: ChangeQueue
    let suggestions: FieldSuggestionStore
    let push: PushController
    /// Every page's versions, told what this reads.
    let versions: StoreVersionStore?

    // MARK: - Loaded

    private(set) var status: ReleaseStatus?
    private(set) var hasLoaded = false
    private(set) var isLoading = false
    /// The Submit sheet is reading the version and its builds again.
    private(set) var isRefreshingBuilds = false
    private(set) var errorMessage: String?
    /// The last load's error, for Refresh's state; nil after one that worked.
    private(set) var loadError: (any Error)?
    /// When the version was last read without an error.
    private(set) var loadedAt: Date?
    /// The version's store page: its languages and What's New.
    private(set) var content: StorePageContent?
    /// The app's In-App Events, for the ones that go with the version.
    private(set) var events: [InAppEvent] = []

    // MARK: - Submit sheet

    var options = SubmissionOptions()
    var isSubmitting = false
    /// "Pushing 5 changes…", "Submitting…".
    var submitProgress: String?
    /// Why the last Submit didn't go, Apple's words under Details.
    var submitError: AppleErrorCopy?
    /// What App Review has and what could go next; nil until it's read.
    var review: ReviewSnapshot?
    var isReadingReview = false
    /// What the review's read under way, or the last one, has gone through.
    var reviewStepsRead: Set<ReviewReadingStep> = []
    @ObservationIgnored var reviewReadNumber = 0
    /// The last read didn't work: the sheet says it doesn't know the rest.
    var reviewFailed = false
    @ObservationIgnored var reviewReadAt: Date?
    @ObservationIgnored var reviewRefreshCount = 0
    /// Unchecked in the sheet, the version too (`ReviewItem.id`).
    var leftOut: Set<String> = []
    /// What an assistant proposed to send with the version, until the sheet
    /// has read what's ready.
    @ObservationIgnored var proposedItems: Set<String>?
    /// What App Store Connect refused, until the item changes.
    var refusals: [String: ReviewRefusal] = [:]
    /// The submission Submit just sent: "Sent a moment ago."
    var justSentID: VersionSubmission.ID?
    /// The submission Cancel Submission… asks about; nil is the version's.
    var cancelingID: VersionSubmission.ID?
    /// The Submit sheet is open: its confirmations show in it, not behind.
    var isSheetOpen = false

    // MARK: - Card actions

    /// The write in flight.
    var busyAction: ReleaseAction?
    /// The action waiting for the person's confirmation.
    var confirming: ReleaseAction?
    var actionError: String?

    /// The Store Page's model, loaded, to accept a What's New suggestion
    /// exactly as the Store Page does. Set by the window.
    @ObservationIgnored var storePageModel: (@MainActor () async -> StorePageViewModel?)?
    /// App Information's kept model once it has read, for App Compliance
    /// and the age rating in the shared blockers (`SubmissionFacts`).
    /// Set by the window; nil until something read App Information.
    @ObservationIgnored var appInformationModel: @MainActor () -> AppInformationViewModel? = { nil }
    /// Reads App Information when nothing has yet, for the Submit sheet.
    /// Set by the window.
    @ObservationIgnored var readAppInformation: (@MainActor () async -> Void)?
    /// Bumped once `readAppInformation` finished, so what depends on the
    /// kept model (not observed itself) is worked out again.
    var appInformationReads = 0
    /// Screenshots' kept model, for the Submit sheet's Screenshots line.
    /// Set by the window; nil until Screenshots was read.
    @ObservationIgnored var screenshotsModel: @MainActor () -> ScreenshotsViewModel? = { nil }
    /// Says something in the window's toast.
    @ObservationIgnored var onMessage: @MainActor (String) -> Void = { _ in }
    /// The version's state changed in App Store Connect: reload what
    /// depends on it.
    @ObservationIgnored var onChanged: @MainActor () -> Void = {}
    @ObservationIgnored var now: () -> Date = { .now }
    /// The checks of events' deep links, for the Submit sheet.
    @ObservationIgnored var eventsStore: InAppEventsStore = .shared
    /// What the app's project claims, for the events' deep links.
    @ObservationIgnored var linkClaims: ProjectLinkClaimsCenter = .shared
    /// The one more read once dates just pushed are no longer trusted.
    @ObservationIgnored let readAgain = InAppEventReadAgain()
    /// What assistants proposed for the version over MCP, waiting on the
    /// card for the person's Confirm.
    @ObservationIgnored var proposals: ReleaseProposalStore = .shared
    /// Apple's questions answered here and not sent yet.
    @ObservationIgnored var questionDrafts: OverviewQuestionDraftStore = .shared
    /// Product pages followed through App Review, and what assistants
    /// suggested to submit.
    @ObservationIgnored var pageStore: ProductPagesStore = .shared
    @ObservationIgnored var pageSuggestions: ProductPageReviewSuggestionStore = .shared
    @ObservationIgnored var eventSuggestions: InAppEventSubmitSuggestionStore = .shared

    /// `events` keeps the checks of the events' deep links, as In-App
    /// Events does.
    init(
        app: StoreApp, services: WorkspaceServices, store: ReleaseStore, queue: ChangeQueue, suggestions: FieldSuggestionStore, push: PushController,
        versions: StoreVersionStore? = nil, events: InAppEventsStore = .shared
    ) {
        self.app = app
        self.services = services
        self.store = store
        self.queue = queue
        self.suggestions = suggestions
        self.push = push
        self.versions = versions
        eventsStore = events
        now = { store.now() }
    }

    // MARK: - Reading

    var phase: ReleasePhase? { status?.phase }

    /// Every page's versions on this one's platform; nil before they were
    /// read.
    var versionContext: StoreVersionContext? {
        guard let version = status?.version else { return nil }
        return versions?.context(for: app.id, platform: version.platform ?? StorePageVersion.iOSPlatform)
    }

    /// "1.4".
    var versionString: String { status?.version.versionString ?? "" }

    /// "Lumen Journal 1.4".
    var versionName: String { "\(app.name) \(versionString)" }

    /// For the sidebar's footer and the toolbar's title: the status once
    /// read, else what was last seen.
    var summary: VersionStatusSummary? {
        if let status {
            let rejected = status.phase == .accepted ? status.submission?.rejectedItems.count ?? 0 : 0
            return VersionStatusSummary(versionString: status.version.versionString, phase: status.phase, releaseDate: status.version.timing.date)
                .holding(rejected: rejected)
        }
        return store.snapshot(for: app.id).map { VersionStatusSummary(versionString: $0.versionString, phase: $0.phase) }
    }

    /// Changes of this app waiting in Review & Push.
    var pendingCount: Int { queue.count(for: app.id) }

    // MARK: - Loading

    /// Reads the version, its builds and submission, its store page and
    /// the app's events. `platform` follows the Store Page's version.
    func load(platform: String? = nil) async {
        guard !isLoading else { return }
        isLoading = true
        defer {
            isLoading = false
            hasLoaded = true
        }
        do {
            // Asked for fewer requests, Apple is asked again by itself: the
            // Overview says so meanwhile.
            let loaded = try await services.outlasting(as: .overview) {
                try await services.release.status(for: app, platform: platform ?? status?.version.platform)
            }
            status = loaded
            errorMessage = nil
            loadError = nil
            loadedAt = now()
            // Submitted again: another rejection would have another reason.
            if let loaded, loaded.phase != .rejected { RejectionStore.shared.remove(for: app.id) }
            if let loaded {
                versions?.note(loaded.version, for: app.id)
                if let moved = store.note(loaded, for: app.id) { announce(moved, version: loaded.version.versionString) }
                await loadDetails(of: loaded)
            }
        } catch {
            loadError = error
            errorMessage = AppleErrorCopy(String(localized: "The version didn’t load.", comment: "kind:error"), error: error).text
        }
    }

    /// The version and, as soon as it's known, what's ready for App
    /// Review: neither waits for the version's texts and events.
    func loadWithReview(refreshCount: Int, onLoaded: @escaping @MainActor () -> Void = {}) async {
        let loading = Task {
            await load()
            onLoaded()
        }
        repeat { await Self.pause() } while isLoading && status == nil
        await readReview(refreshCount: refreshCount)
        await loading.value
    }

    /// After a write: a read that started before it doesn't have what it
    /// changed. It's waited for, then the version is read again.
    func loadAfterWrite() async {
        while isLoading { await Self.pause() }
        await load()
    }

    /// For what can't start without the version: a read under way is waited
    /// for, not asked twice.
    func loadIfUnread() async {
        while isLoading, !Task.isCancelled { await Self.pause() }
        guard status == nil, !Task.isCancelled else { return }
        await load()
    }

    /// A moment that also passes once the task that waits was cancelled.
    static func pause() async {
        await Task { try? await Task.sleep(for: .milliseconds(50)) }.value
    }

    /// Reads the version again for the Submit sheet: its builds, which
    /// change while Apple processes a new upload (before, the list was
    /// read once when the app was opened, and a build uploaded since never
    /// showed), and after a Submit that stopped halfway, its phased
    /// release, attached build and submission. Keeps what the person
    /// chose: the build they picked, unless it can't be chosen any more,
    /// and every other answer. A version that moved on (submitted or
    /// replaced elsewhere) loads again.
    func refreshStatus() async {
        guard !isLoading, !isRefreshingBuilds, let current = status else { return }
        isRefreshingBuilds = true
        defer { isRefreshingBuilds = false }
        guard let loaded = try? await services.release.status(for: app, platform: current.version.platform) else { return }
        guard loaded.version.id == current.version.id, loaded.phase == current.phase else {
            isRefreshingBuilds = false
            await load(platform: current.version.platform)
            return
        }
        let pickedByPerson = options.buildID != Self.defaultBuildID(in: current)
        status = loaded
        let stillChoosable = loaded.builds.contains { $0.id == options.buildID && $0.isSelectable }
        guard !pickedByPerson || !stillChoosable else { return }
        options.buildID = Self.defaultBuildID(in: loaded)
        if let known = knownEncryption { options.encryption = known }
    }

    /// The build the sheet starts with: the newest that's ready.
    static func defaultBuildID(in status: ReleaseStatus) -> ReleaseBuild.ID? {
        status.builds.first(where: \.isSelectable)?.id
    }

    /// The events, which can go with the version or without it, and what
    /// only the card before submitting and the sheet need: the texts. The
    /// sheet's choices start over from App Store Connect's, except while a
    /// Submit runs (a push it makes reads the version again midway).
    private func loadDetails(of status: ReleaseStatus) async {
        async let eventsRead = readEvents()
        if status.phase == .prepare || status.phase == .rejected {
            if let read = try? await services.storePage.content(for: app, versionID: status.version.id) {
                content = read
                versions?.note(read, for: app.id)
            }
            if !isSubmitting { resetOptions() }
        }
        _ = await eventsRead
    }

    /// The sheet's choices to start with: the newest build that's ready,
    /// how App Store Connect says the version is released, and the encryption answer already given.
    func resetOptions() {
        guard let status else { return }
        var options = SubmissionOptions()
        options.buildID = Self.defaultBuildID(in: status)
        options.timing = status.version.timing.kind
        options.releaseDate = status.version.timing.date ?? defaultReleaseDate
        options.isPhased = !status.isFirstVersion
        self.options = options
        self.options.encryption = knownEncryption
    }

    /// A week from now, at 9:00.
    private var defaultReleaseDate: Date {
        let calendar = Calendar.current
        let day = calendar.date(byAdding: .day, value: 7, to: now()) ?? now()
        return calendar.date(bySettingHour: 9, minute: 0, second: 0, of: day) ?? day
    }

    /// The answer the chosen build carries, else the one kept in App
    /// Information → Export Compliance.
    var knownEncryption: EncryptionAnswer? {
        EncryptionAnswer.known(saved: EncryptionAnswer(services.appInformation.notes.notes(for: app.id).exportAnswers), build: selectedBuild)
    }

    var selectedBuild: ReleaseBuild? {
        status?.builds.first { $0.id == options.buildID }
    }

    /// Another build may carry another encryption answer.
    func useBuild(_ build: ReleaseBuild) {
        options.buildID = build.id
        if let known = knownEncryption { options.encryption = known }
    }

    /// Reads the events again when the sheet opens: a deep link, art or
    /// dates added on the event's page and pushed since show there.
    func refreshEvents() async {
        await readEvents()
    }

    /// Reads the app's events; keeps the ones read before when it fails.
    /// Dates pushed in the last two minutes stand over a read that doesn't
    /// show them yet, and the events are read once more after
    /// (`InAppEventPushedDates`). The suggestions kept for them are settled
    /// the way In-App Events does (`InAppEventsStore.noteRead`).
    @discardableResult
    func readEvents() async -> Bool {
        guard let read = try? await services.inAppEvents.events(for: app) else { return false }
        let settled = InAppEventPushedDates(appID: app.id, history: push.history, now: now()).settle(read)
        events = settled.events
        eventsStore.noteRead(settled.events, for: app.id)
        readAgain.schedule(at: settled.readAgainAt, now: now()) { [weak self] in await self?.refreshEvents() }
        return true
    }

    /// The events with App Review beside the version, for In-App Events'
    /// "Goes with 1.4".
    var eventsGoingWithVersion: [InAppEvent] {
        let inSubmission = Set(status?.submission?.eventIDs ?? [])
        return events.filter { inSubmission.contains($0.id) }
    }

    // MARK: - Telling

    /// The version moved since Atlas last looked.
    private func announce(_ phase: ReleasePhase, version: String) {
        guard let text = Self.announcement(phase, version: version, appName: app.name) else { return }
        onMessage(text)
        ReleaseNotifier.shared.post(text, appName: app.name, appID: app.id)
    }

    /// "Lumen Journal 1.4 is approved and waiting for you."
    static func announcement(_ phase: ReleasePhase, version: String, appName: String) -> String? {
        let name = "\(appName) \(version)"
        switch phase {
        case .prepare, .waitingForReview: return nil
        case .inReview: return String(localized: "App Review is looking at \(name).")
        case .rejected: return String(localized: "App Review sent \(name) back. Its message is in App Store Connect.")
        case .accepted:
            return String(
                localized: "Apple accepted \(name). Something else you sent with it still needs a change.",
                comment: "kind:notification · version accepted, another item of the submission isn’t"
            )
        case .pendingDeveloperRelease: return String(localized: "\(name) is approved and waiting for you to release it.")
        case .pendingAppleRelease: return String(localized: "\(name) is approved. Apple releases it.")
        case .phased: return String(localized: "\(name) is on the App Store, rolling out over 7 days.")
        case .live: return String(localized: "\(name) is on the App Store for everyone.")
        }
    }

    #if DEBUG
    /// DEBUG scenes and tests: the status as if just read.
    func load(status: ReleaseStatus, content: StorePageContent?, events: [InAppEvent], review: ReviewSnapshot? = nil) {
        self.status = status
        self.content = content
        self.events = events
        self.review = review
        hasLoaded = true
        versions?.note(status.version, for: app.id)
        store.note(status, for: app.id)
        resetOptions()
    }
    #endif
}
