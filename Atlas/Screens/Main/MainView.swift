//
//  MainView.swift
//  Atlas
//

import SwiftUI

/// The main window once an API key is connected: the app library in the
/// sidebar, the selected app's workspace in the detail column, the Review &
/// Push sheet (To Push and Activity), and Refresh: what it reads again
/// and how it went (`WorkspaceNavigator.refreshState`). Right after a key
/// is connected it shows "Loading your apps…" until the first sync is done. It asks App
/// Store Connect for the team's name once, for the account switcher. With
/// `prefetchesSections`, the open app's other sections are read ahead in
/// the background (`SectionPrefetcher`), so they open already loaded.
struct MainView: View {
    @State private var viewModel: AppListViewModel
    @State private var summaries: AppSummaryStore
    @State private var navigator: WorkspaceNavigator
    @State private var sectionModels: WorkspaceSectionModels
    /// What covers the whole window, e.g. an event's artwork full size.
    @State private var cover = WindowCover()
    @State private var isSyncing: Bool
    /// The first sync read every app: "Your 6 apps are ready" waits for
    /// Open Atlas.
    @State private var isSyncRead = false
    /// Open Atlas was clicked but Free's app is still to pick (board 102):
    /// the first sync finishes with that choice, and Back undoes the key.
    @State private var finishesSyncOnFreeAppChoice = false
    @State private var columnVisibility = NavigationSplitViewVisibility.all
    private let services: WorkspaceServices
    /// The same for the sections and the overview's numbers, which share
    /// what they read (`WorkspaceServices.sharingReads`).
    private let sharing: WorkspaceServices
    private let accounts: [TeamAccount]
    private let currentAccountID: TeamAccount.ID?
    private let onSelectAccount: (TeamAccount) -> Void
    private let onAddKey: () -> Void
    private let onFirstSyncFinished: () -> Void
    /// Cancel on "Reading your apps…"; nil hides it.
    private let onCancelFirstSync: (() -> Void)?
    private let onTeamNameFound: (String) -> Void
    /// Reads the open app's other sections ahead.
    private let prefetchesSections: Bool
    /// The first-run tour's tips (board 63).
    @State private var tour: FirstRunTour
    /// The tour starts by itself the first time this Mac shows an app.
    private let startsTourOnFirstRun: Bool

    @Environment(ChangeQueue.self) private var changes
    /// Every page's versions; nil in previews without the app's.
    @Environment(StoreVersionStore.self) private var versions: StoreVersionStore?
    @Environment(PushController.self) private var push
    @Environment(AppPreferences.self) private var preferences
    @Environment(PricingModeStore.self) private var pricingModes
    @Environment(MCPServerController.self) private var assistants
    @Environment(KeyAssistantController.self) private var keyAssistant
    @Environment(TranslationPreferences.self) private var translation
    @Environment(FieldSuggestionStore.self) private var suggestions
    @Environment(ClaudeCodeLauncher.self) private var launcher
    /// Nil in previews and scenes without the app's gate.
    @Environment(ProGate.self) private var pro: ProGate?
    @Environment(AppSession.self) private var session: AppSession?
    @Environment(AnalyticsStore.self) private var analytics
    @Environment(ReviewsStore.self) private var reviews
    @Environment(EventArtworkStudio.self) private var artwork
    @Environment(InAppEventsStore.self) private var events
    @Environment(ProductPagesStore.self) private var productPages
    @Environment(ReleaseStore.self) private var releases
    /// Review & Push's finished pushes, for get_push_history; nil in previews.
    @Environment(PushHistory.self) private var pushHistory: PushHistory?
    /// The menu bar's view of what runs and what waits; nil in previews.
    @Environment(BackgroundWork.self) private var background: BackgroundWork?
    /// The Sample App; nil in previews and DEBUG scenes.
    @Environment(SampleSession.self) private var sample: SampleSession?
    @Environment(\.isSampleApp) private var isSampleApp

    init(
        credentials: AppStoreConnectCredentials,
        accounts: [TeamAccount],
        isFirstSync: Bool = false,
        onSelectAccount: @escaping (TeamAccount) -> Void = { _ in },
        onAddKey: @escaping () -> Void = {},
        onFirstSyncFinished: @escaping () -> Void = {},
        onCancelFirstSync: (() -> Void)? = nil,
        onTeamNameFound: @escaping (String) -> Void = { _ in },
        kept: MainWindowState? = nil
    ) {
        self.init(
            services: .live(client: AppStoreConnectClient(credentials: credentials, reads: .shared, waits: .shared)),
            accounts: accounts,
            currentAccountID: credentials.keyID,
            isFirstSync: isFirstSync,
            onSelectAccount: onSelectAccount,
            onAddKey: onAddKey,
            onFirstSyncFinished: onFirstSyncFinished,
            onCancelFirstSync: onCancelFirstSync,
            onTeamNameFound: onTeamNameFound,
            prefetchesSections: true,
            tourDefaults: FirstRunTour.liveDefaults,
            startsTourOnFirstRun: true,
            kept: kept
        )
    }

    /// With existing services — DEBUG scenes and previews, which read
    /// sections ahead only when asked (`prefetchesSections`), so their
    /// openings run on the models the sections make.
    init(
        services: WorkspaceServices,
        accounts: [TeamAccount] = [],
        currentAccountID: TeamAccount.ID? = nil,
        selectedAppID: StoreApp.ID? = nil,
        section: AppWorkspaceSection = .overview,
        presentedSheet: WorkspaceSheet? = nil,
        isFirstSync: Bool = false,
        onSelectAccount: @escaping (TeamAccount) -> Void = { _ in },
        onAddKey: @escaping () -> Void = {},
        onFirstSyncFinished: @escaping () -> Void = {},
        onCancelFirstSync: (() -> Void)? = nil,
        onTeamNameFound: @escaping (String) -> Void = { _ in },
        prefetchesSections: Bool = false,
        tourDefaults: UserDefaults? = nil,
        startsTourOnFirstRun: Bool = false,
        kept: MainWindowState? = nil
    ) {
        self.services = services
        let sharing = services.sharingReads
        self.sharing = sharing
        self.prefetchesSections = prefetchesSections
        _tour = State(initialValue: FirstRunTour(defaults: tourDefaults))
        self.startsTourOnFirstRun = startsTourOnFirstRun
        self.accounts = accounts
        self.currentAccountID = currentAccountID
        self.onSelectAccount = onSelectAccount
        self.onAddKey = onAddKey
        self.onFirstSyncFinished = onFirstSyncFinished
        self.onCancelFirstSync = onCancelFirstSync
        self.onTeamNameFound = onTeamNameFound
        _isSyncing = State(initialValue: isFirstSync)
        // A window the Sample App covered comes back as it was.
        let make: () -> MainWindowState.Content = {
            MainWindowState.Content(
                viewModel: AppListViewModel(services: services.appList, selectedAppID: selectedAppID), summaries: AppSummaryStore(services: sharing),
                navigator: WorkspaceNavigator(section: section), sectionModels: WorkspaceSectionModels()
            )
        }
        let window = kept?.content(or: make) ?? make()
        _viewModel = State(initialValue: window.viewModel)
        _summaries = State(initialValue: window.summaries)
        _sectionModels = State(initialValue: window.sectionModels)
        let navigator = window.navigator
        #if DEBUG
        // A scene with the sidebar hidden, as the design's 860-point boards.
        if NavigationDebugLaunch.hidesSidebar { _columnVisibility = State(initialValue: .detailOnly) }
        #endif
        switch presentedSheet {
        case .review: navigator.openReview(on: .toPush)
        case let .proposals(client):
            navigator.reviewProposals(from: client)
            navigator.openReview(on: .toPush)
        case .activity: navigator.openActivity()
        case .assistantSetup: navigator.isAssistantSetupPresented = true
        case nil: break
        }
        _navigator = State(initialValue: navigator)
    }

    var body: some View {
        content
            .sheet(isPresented: $navigator.isReviewPresented, onDismiss: navigator.reviewDidClose) {
                ReviewPushSheet(viewModel: reviewViewModel())
                    .pageControlSize()
            }
            // Details… on the status line's "Couldn’t update".
            .sheet(isPresented: $navigator.isRefreshDetailsPresented) { refreshErrorSheet }
            .sheet(isPresented: $navigator.isAssistantSetupPresented, onDismiss: assistantSetupDidClose, content: {
                AssistantSetupSheet(
                    assistants: assistants,
                    keyAssistant: keyAssistant,
                    appName: viewModel.selectedApp?.name ?? String(localized: "your app"),
                    appID: viewModel.selectedApp?.id,
                    launcher: launcher,
                    method: navigator.assistantSetupMethod,
                    reason: navigator.setupStartsSuggestEverything ? AssistantSetupSheet.suggestEverythingReason : nil
                )
                .pageControlSize()
            })
            // What the Sample App only shows: it needs the person's own app.
            .sheet(item: $navigator.sampleNeed) { need in
                SampleNeedsSheet(need: need)
                    .pageControlSize()
            }
            // Show Output, for runs Atlas started from any screen.
            .sheet(item: shownRun) { run in
                ClaudeCodeRunOutputSheet(runID: run.id)
                    .pageControlSize()
            }
            // Submit for Review, from everywhere that offers it.
            .sheet(isPresented: $navigator.isSubmitPresented) {
                navigator.submitDidClose()
            } content: {
                if let release = selectedRelease {
                    SubmitSheet(viewModel: release, intent: navigator.submitIntent ?? .version) { navigator.submitExit = $0 }
                        .pageControlSize()
                }
            }
            // The paywall, from whatever needed Pro or the toolbar's button.
            .sheet(item: Binding(get: { pro?.paywall }, set: { pro?.paywall = $0 })) { model in
                PaywallSheet(model: model) { continues in pro?.finish(model, continues: continues) }
                    .pageControlSize()
            }
            // Free works on one app: another opens the paywall and the
            // selection stays where it was.
            .onChange(of: viewModel.selectedAppID) { old, new in
                guard let pro, let new, !pro.mayOpen(appID: new) else { return }
                viewModel.selectedAppID = old
                pro.require(.secondApp) { viewModel.selectedAppID = new }
            }
            .onAppear { summaries.versions = versions }
            .task { configurePush() }
            .task { configureRefresh() }
            .task { attachAssistants() }
            .onDisappear(perform: detachAssistants)
            .task { await loadLibrary { navigator.noteFirstRead(problem: $0) } }
            // What the menu bar shows and the checks it makes on its own
            // (reviews, versions in flight, analytics reports).
            .task { attachBackgroundWork() }
            .onChange(of: viewModel.apps, initial: true) { background?.library = viewModel.apps }
            // The version's status, for the sidebar's footer, whatever section shows.
            .task(id: viewModel.selectedAppID) { await loadSelectedRelease() }
            // The open app's other sections, read ahead.
            .modifier(SectionPrefetchModifier(app: prefetchesSections && !isSyncing ? viewModel.selectedApp : nil, services: sharing, keyID: currentAccountID))
            // What App Review may reject, as the queue changes.
            .modifier(ReviewRiskFollowing(library: viewModel, navigator: navigator, sectionModels: sectionModels, services: sharing))
            .task {
                if let name = await viewModel.findTeamName() { onTeamNameFound(name) }
            }
            .onChange(of: navigator.hidesSidebar) {
                columnVisibility = navigator.hidesSidebar ? .detailOnly : .all
            }
            .onChange(of: columnVisibility, initial: true) {
                navigator.isSidebarShown = columnVisibility != .detailOnly
            }
            .onChange(of: navigator.requestedAppID) {
                guard let appID = navigator.requestedAppID else { return }
                viewModel.selectedAppID = appID
                navigator.consumeAppRequest()
            }
            // Refresh: the app list, the version and its builds, and the
            // open section, each saying when it's done.
            .onChange(of: navigator.refreshCount) { refreshWindow(count: navigator.refreshCount) }
            // Said once, politely, when a refresh ends.
            .onChange(of: navigator.refreshState) { old, new in RefreshText.announceEnd(from: old, to: new) }
            // Outermost, so the sheets see them too.
            .environment(cover)
            .environment(navigator)
            .environment(summaries)
            .environment(sectionModels)
            // The first run's tour (board 63), once an app shows.
            .modifier(FirstRunTourStarter(
                tour: tour, isReady: !isSyncing && viewModel.selectedApp != nil, startsOnFirstRun: startsTourOnFirstRun,
                navigator: navigator, columnVisibility: $columnVisibility
            ))
            .focusedSceneValue(\.workspaceNavigator, isSyncing ? nil : navigator)
    }

    @ViewBuilder
    private var content: some View {
        if isSyncing {
            FirstSyncView(
                progress: FirstSyncProgress(
                    appCount: viewModel.hasLoaded ? viewModel.apps.count : nil,
                    syncedCount: viewModel.apps.count { summaries.isSettled($0.id) },
                    teamName: accounts.first { $0.id == currentAccountID && $0.isNamed }?.name,
                    syncedNames: viewModel.apps.filter { summaries.isSettled($0.id) }.map(\.name)
                ),
                onCancel: onCancelFirstSync,
                onOpen: openAction
            )
        } else if let pro, choosesFreeApp(pro) {
            FreeAppChoiceScreen(pro: pro, library: viewModel, onBack: freeAppChoiceBack, onChosen: freeAppChosen)
        } else {
            library
        }
    }

    private var library: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            AppSidebar(
                viewModel: viewModel, summaries: summaries, accounts: accounts, currentAccountID: currentAccountID,
                counts: viewModel.selectedApp.map(counts) ?? SectionBadgeCounts(), version: viewModel.selectedApp.flatMap(versionSummary),
                onSelectAccount: onSelectAccount, onAddKey: onAddKey, onVersion: openVersion
            )
            .navigationSplitViewColumnWidth(min: 220, ideal: Metrics.sidebarWidth, max: 360)
        } detail: {
            detail
        }
        .modifier(WindowCoverModifier(cover: cover))
    }

    @ViewBuilder
    private var detail: some View {
        if let app = viewModel.selectedApp {
            AppWorkspaceView(app: app, library: viewModel.apps.map(\.id), services: sharing, counts: counts(app), version: versionSummary(app))
                .id(app.id)
        } else if viewModel.isLoading, viewModel.apps.isEmpty {
            OverviewSkeleton()
                .padding(Spacing.xxLarge)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        } else if !viewModel.apps.isEmpty {
            ContentUnavailableView("Select an app", systemImage: "sidebar.left", description: Text("Pick an app in the sidebar to localize it."))
        }
    }

    // MARK: - Sections and the version

    /// The app's counts per section, for the sidebar and the section menu.
    private func counts(_ app: StoreApp) -> SectionBadgeCounts {
        SectionBadgeCounts(
            appID: app.id,
            suggestions: suggestions,
            screenshots: services.screenshots.documentCenter,
            captionsWait: versions?.captionsWait(for: app.id) ?? false,
            pricing: SectionBadgeCounts.pricingCount(appID: app.id, summaries: summaries, modes: pricingModes, changes: changes, retention: .shared),
            checking: sectionModels.keptModels(for: app.id)?.storePage?.isCheckingSuggestions == true ? [.storePage] : [],
            extras: SectionBadgeCounts.Extras(
                newFindings: navigator.section == .analytics ? 0 : analytics.findingsBadgeCount(for: app.id),
                // Suggested replies are Pro: in Free there are none to accept.
                reviewReplies: pro.isFree ? 0 : reviews.suggestionCount(for: app.id),
                eventLanguages: events.count(for: app.id, changes: changes.changes(for: app.id, section: .inAppEvents)),
                complianceAnswers: SectionBadgeCounts.complianceCount(
                    appID: app.id, model: sectionModels.models(for: app.id).appInformation, notes: services.appInformation.notes
                ),
                productPages: productPages.count(for: app.id),
                releaseProposals: ReleaseProposalStore.shared.pending(for: app.id).count,
                nominations: NominationsStore.shared.count(for: app.id),
                needsYou: SectionBadgeCounts.needsYou(appID: app.id, repliesArePro: !pro.isFree),
                blockers: SubmissionBlocker.sectionCounts(of: sectionModels.models(for: app.id).release),
                oldPricesMissing: SectionBadgeCounts.oldPricesMissing(appID: app.id, changes: changes),
                due: sectionModels.models(for: app.id).release?.phase == .prepare ? nil : ageRatingDeadlines.deadline(for: app.id)
            )
        )
    }

    /// The selected app's version on its way to the App Store: one model
    /// for the Overview's card, the Submit sheet and the sidebar's footer,
    /// kept with the app's other section models.
    private var selectedRelease: ReleaseViewModel? {
        guard let app = viewModel.selectedApp else { return nil }
        let kept = sectionModels.models(for: app.id)
        if let model = kept.release { return model }
        let model = ReleaseViewModel(
            app: app, services: sharing, store: releases, queue: changes, suggestions: suggestions, push: push, versions: versions, events: events
        )
        model.storePageModel = { [sectionModels, sharing, changes, versions, suggestions, summaries] in
            await sectionModels.models(for: app.id).loadedStorePage {
                StorePageViewModel(
                    app: app, services: sharing.storePage, queue: changes, versions: versions, suggestions: suggestions, summaries: summaries
                )
            }
        }
        let refreshCount: @MainActor () -> Int = { [navigator] in navigator.refreshCount }
        model.readSections(from: { [sectionModels] in sectionModels.models(for: app.id) }, refreshCount: refreshCount, summaries: summaries)
        model.onMessage = { [navigator] text in navigator.toast = WorkspaceToast(message: ToastMessage(text: text)) }
        model.onChanged = { [navigator] in navigator.refreshAfterChange(.version(of: app.id)) }
        kept.release = model
        return model
    }

    private func loadSelectedRelease() async {
        guard let release = selectedRelease else { return }
        #if DEBUG
        await release.loadWithReview(refreshCount: navigator.refreshCount) { ReleaseDebugLaunch.applyPending(to: release, navigator: navigator) }
        #else
        await release.loadWithReview(refreshCount: navigator.refreshCount)
        #endif
    }

    /// Review & Push for the selected app, or for every app's proposals
    /// from one assistant when the toolbar indicator opened it.
    private func reviewViewModel() -> ReviewPushViewModel {
        let review = ReviewPushViewModel(
            queue: changes, push: push, selectedAppID: viewModel.selectedAppID,
            appName: { [viewModel] id in viewModel.apps.first { $0.id == id }?.name ?? id },
            pushConfirmation: preferences.pushConfirmation, confirmsPriceIncreases: preferences.confirmsPriceIncreases
        )
        review.editableVersion = { [sectionModels, viewModel] in viewModel.selectedAppID.flatMap { sectionModels.models(for: $0).releaseVersion } }
        review.suggestionCounts = { viewModel.selectedApp.map(counts) }
        navigator.configure(review)
        return review
    }

    /// Points Review & Push at this account and reloads what a push changed:
    /// every push that changed something runs Refresh, for the sections
    /// that show it.
    private func configurePush() {
        push.transport = services.push
        push.appName = { [viewModel] id in viewModel.apps.first { $0.id == id }?.name ?? id }
        push.onPushed = { [navigator, pushHistory] apps in
            navigator.refreshAfterChange(.pushed(apps))
            // In the sample nothing goes live: the push itself said so.
            if !SampleStage.isOpen, let toast = WorkspaceToast.goesLive(appIDs: Set(apps.keys), records: pushHistory?.records ?? []) { navigator.toast = toast }
        }
        push.screenshots.attach(ScreenshotPushWorkspace(teamName: teamName, services: services, apps: loadedApps))
    }

    /// Setup opened from Suggest Everything… that ends with an assistant
    /// connected offers to start it.
    private func assistantSetupDidClose() {
        navigator.assistantSetupMethod = nil
        guard navigator.setupStartsSuggestEverything else { return }
        navigator.setupStartsSuggestEverything = false
        if case let .connected(client) = assistants.assistantStatus {
            navigator.toast = .connected(client)
        }
    }
}

// MARK: - The library and background work

extension MainView {
    /// The window's account went away. Under the Sample App it's only
    /// covered: assistants go on seeing its apps.
    private func detachAssistants() {
        if !isSampleApp, sample?.isShown == true, session?.credentials != nil { return }
        // Another window attached itself already (the sample closed).
        if isSampleApp, assistants.workspace?.isSample == false { return }
        assistants.workspace = nil
    }

    /// Lets connected assistants read and propose for this account, and
    /// the toolbar open any app's screenshot proposals.
    private func attachAssistants() {
        // With an account, assistants see its apps and never the sample.
        guard !isSampleApp || session?.credentials == nil else { return }
        // So a project folder that builds another app is asked about.
        launcher.bundleIDLookup = { [viewModel] appID in viewModel.apps.first { $0.id == appID }?.bundleID }
        services.screenshots.documentCenter?.librarySource = { [viewModel, services] appID in
            guard let app = viewModel.apps.first(where: { $0.id == appID }),
                  let primaryLocale = app.primaryLocale.flatMap(StoreLocaleCatalog.locale(code:)) ?? StoreLocaleCatalog.locale(code: "en-US")
            else { return nil }
            return ScreenshotsDocumentCenter.Source(app: app, services: services.screenshots, primaryLocale: primaryLocale)
        }
        assistants.workspace = MCPWorkspace(
            teamName: teamName,
            // Product pages as the section read them, while that's fresh.
            services: services.keepingProductPages { [sectionModels, navigator] in sectionModels.freshProductPages($0, refreshCount: navigator.refreshCount) },
            changes: changes,
            pricingModes: pricingModes,
            apps: loadedApps,
            glossary: { [translation] in translation.glossary },
            commission: { [preferences] in Commission(preferenceRate: preferences.commissionRate) },
            suggestions: suggestions, versions: versions,
            push: { [push] in MCPPushSnapshot(push) }, selectedApp: { [viewModel] in viewModel.selectedApp },
            pushHistory: { [pushHistory] in pushHistory?.records ?? [] },
            translationSource: { [translation] in translation.sourceLocaleCode },
            isPro: { [pro] in pro.map { !$0.isFree } },
            linkAccount: { [session] in session?.campaignLinkAccount },
            isSample: isSampleApp
        )
    }

    /// The run Show Output shows, as the sheet's item.
    private var shownRun: Binding<ShownRun?> {
        Binding { launcher.shownRunID.map(ShownRun.init) } set: { launcher.shownRunID = $0?.id }
    }

    private struct ShownRun: Identifiable {
        let id: ClaudeCodeRun.ID
    }

    private var teamName: String {
        accounts.first { $0.id == currentAccountID }?.name ?? String(localized: "This account")
    }

    /// The library, loading it first when the sidebar hasn't yet.
    private var loadedApps: @MainActor () async throws -> [StoreApp] {
        { [viewModel] in
            if !viewModel.hasLoaded { await viewModel.load() }
            if let message = viewModel.errorMessage, viewModel.apps.isEmpty { throw MCPToolError.unavailable(message) }
            return viewModel.apps
        }
    }

    /// "Version 1.4 · Not submitted yet": the status once read, else what
    /// the Store Page's summary knows; the next version once it's written
    /// for, though only Atlas has it.
    private func versionSummary(_ app: StoreApp) -> VersionStatusSummary? {
        let release = sectionModels.models(for: app.id).release
        return releases.summary(for: app.id, model: release, storePage: summaries.storePage[app.id]?.value, versions: versions)
    }

    /// The sidebar's footer: the one thing the version waits for.
    private func openVersion() {
        guard let app = viewModel.selectedApp, let release = selectedRelease else { return }
        navigator.openVersion(versionSummary(app)?.action, isRead: release.status != nil)
        if release.status == nil { Task { await release.loadIfUnread() } }
    }

    /// The age rating answers Apple wants from every app by a day.
    private var ageRatingDeadlines: AgeRatingDeadlineReader {
        AgeRatingDeadlineReader(summaries: summaries, queue: changes, now: releases.now, model: sectionModels.keptAppInformation)
    }

    /// Where Apple keeps an app off sale.
    private var offSale: OffSaleReader {
        OffSaleReader(summaries: summaries, model: sectionModels.keptAppInformation)
    }

    /// Lets the menu bar check this account and open its places, while
    /// the window is on screen or hidden.
    private func attachBackgroundWork() {
        guard let background else { return }
        let handlers = MainWindowBackground(
            library: viewModel, navigator: navigator, services: services, releases: releases, analytics: analytics, reviews: reviews,
            artwork: artwork, productPages: productPages, launcher: launcher, keyAssistant: keyAssistant, isSyncing: { isSyncing },
            selectedRelease: { selectedRelease },
            watchSources: WatchSources(
                isOn: { [preferences] in preferences.lookForImprovements },
                isPro: { [pro] in pro?.isFree != true },
                keptModels: { [sectionModels] in sectionModels.keptModels(for: $0) },
                suggestions: suggestions,
                changes: changes,
                versions: versions,
                quota: { [currentAccountID] in currentAccountID.flatMap { AppStoreConnectQuota.shared.rateLimit(keyID: $0) } }
            ),
            pushRecords: { [pushHistory] in pushHistory?.records ?? [] }
        )
        AutoReplyCenter.shared.isPro = { [pro] in !pro.isFree }
        AutoReplyCenter.shared.sendFromNotification = { await handlers.sendReplyFromNotification(appID: $0, reviewID: $1) }
        background.library = viewModel.apps
        background.isFree = { [pro] in pro.isFree }
        background.freeAppID = { [pro] in pro?.freeAppID }
        background.ageRatingDeadline = { [ageRatingDeadlines] in ageRatingDeadlines.deadline(for: $0) }
        background.offSale = { [offSale] in offSale.notices(for: $0) }
        background.checkHandler = { await handlers.check() }
        background.tickHandler = { await handlers.sendDueReplies() }
        background.openHandler = { handlers.open($0) }
    }

    /// The apps, then their summaries and, alongside, their icons: one
    /// request per app that doesn't hold up the first sync. `onAppsRead`
    /// runs as soon as the list is in, with what went wrong.
    private func loadLibrary(onAppsRead: (RefreshProblem?) -> Void = { _ in }) async {
        let viewModel = viewModel
        viewModel.initialSelection = { [pro] apps in
            FreeAppChoice.initialSelection(
                apps: apps.map(\.id), isFree: pro.isFree, freeAppID: pro?.freeAppID,
                needsChoice: pro?.needsFreeAppChoice(appCount: apps.count) ?? false
            )
        }
        await services.load(viewModel, as: navigator.section)
        onAppsRead(viewModel.lastError.flatMap(RefreshProblem.make(for:)))
        async let icons: Void = viewModel.loadIcons()
        await summaries.prefetch(viewModel.apps)
        if isSyncing, !Task.isCancelled {
            isSyncRead = true
        }
        await icons
    }

    // MARK: - Refresh

    /// What Refresh needs from the window: to forget what it will read
    /// again; the key's role, for View only; and what Review & Push counts,
    /// so it opens on Activity when nothing waits.
    private func configureRefresh() {
        navigator.willRefresh = { [sectionModels] scope, count in sectionModels.prepareRefresh(scope, after: count) }
        navigator.readOnlyRole = { [accounts, currentAccountID] in
            RefreshRun.readOnlyRole(accounts.first { $0.id == currentAccountID }?.role)
        }
        navigator.pendingReviewCount = { [changes, push] in
            PushQueueSnapshot(queue: changes, screenshots: push.screenshots).count
        }
    }

    /// "Couldn’t Update from App Store Connect", from Details….
    @ViewBuilder
    private var refreshErrorSheet: some View {
        if case let .failed(copy, lastUpdated) = navigator.refreshState {
            RefreshErrorSheet(copy: copy, lastUpdated: lastUpdated) { navigator.refresh() }
                .pageControlSize()
        }
    }

    /// Refresh number `count` (`RefreshWindowReader`).
    private func refreshWindow(count: Int) {
        summaries.invalidate(navigator.refreshScope)
        RefreshWindowReader.read(
            count, navigator: navigator, release: selectedRelease, appID: viewModel.selectedAppID, models: sectionModels, waits: services.waits
        ) { [scope = navigator.refreshScope] report in
            guard scope != .everything else { return await loadLibrary(onAppsRead: report) }
            await RefreshWindowReader.readChanged(scope, library: viewModel, summaries: summaries, report: report)
        }
    }

    /// Open Atlas, once the first sync read every app.
    private var openAction: (() -> Void)? {
        guard isSyncRead else { return nil }
        return { openAfterFirstSync() }
    }

    /// Open Atlas on "Your 6 apps are ready": the library, and the tour;
    /// in Free with more than one app, first which app is Free's.
    private func openAfterFirstSync() {
        isSyncing = false
        isSyncRead = false
        if let pro, choosesFreeApp(pro) {
            finishesSyncOnFreeAppChoice = true
        } else {
            onFirstSyncFinished()
        }
    }

    /// “Which app is yours to manage on Free?” instead of the library:
    /// once the apps are in, with none open yet, or when Settings asked.
    private func choosesFreeApp(_ pro: ProGate) -> Bool {
        guard viewModel.hasLoaded, pro.needsFreeAppChoice(appCount: viewModel.apps.count) else { return false }
        return viewModel.selectedAppID == nil || pro.isChoosingFreeApp
    }

    /// Back on “Which app is yours?”: after the first sync, to Connect
    /// without the key; from Settings, to the app; otherwise none.
    private var freeAppChoiceBack: (() -> Void)? {
        if finishesSyncOnFreeAppChoice, let onCancelFirstSync { return onCancelFirstSync }
        guard pro?.isChoosingFreeApp == true, pro?.freeAppID != nil else { return nil }
        return { pro?.isChoosingFreeApp = false }
    }

    private func freeAppChosen() {
        guard finishesSyncOnFreeAppChoice else { return }
        finishesSyncOnFreeAppChoice = false
        onFirstSyncFinished()
    }
}
