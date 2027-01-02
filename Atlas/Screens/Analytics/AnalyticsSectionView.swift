//
//  AnalyticsSectionView.swift
//  Atlas
//

import SwiftUI

/// The Analytics section of an app's workspace (⌘9): builds the view model
/// over the shared store, downloads Apple's reports when today's check
/// hasn't happened, and reads what the other sections know to explain the
/// numbers (kept with the model, read again after Refresh, a push or when
/// old).
struct AnalyticsSectionView: View {
    let app: StoreApp
    let services: WorkspaceServices
    /// Every app in the library, for the settings sheet.
    let library: [StoreApp.ID]

    @State private var viewModel: AnalyticsViewModel?
    @Environment(AnalyticsStore.self) private var store
    @Environment(AppSummaryStore.self) private var summaries
    @Environment(PushHistory.self) private var history
    @Environment(PushController.self) private var push
    @Environment(ChangeQueue.self) private var changes
    @Environment(WorkspaceNavigator.self) private var navigator
    @Environment(AppSession.self) private var session: AppSession?
    @Environment(ReviewsStore.self) private var reviewsStore: ReviewsStore?
    /// Every page's versions; nil in previews without the main window.
    @Environment(StoreVersionStore.self) private var versions: StoreVersionStore?
    /// The window's kept models; nil in previews without the main window.
    @Environment(WorkspaceSectionModels.self) private var sectionModels: WorkspaceSectionModels?

    var body: some View {
        Group {
            if let viewModel = shownModel {
                AnalyticsView(
                    viewModel: viewModel,
                    waitingCount: waitingCount,
                    onAct: { action, text in
                        navigator.follow(action, origin: AnalyticsOrigin(appID: app.id, text: text, tab: viewModel.tab))
                    },
                    stabilityRelease: stabilityRelease,
                    loadRating: loadRating,
                    onOpenReviews: { navigator.open(.reviews, appID: app.id) }
                )
                .sheet(isPresented: Binding(get: { viewModel.isSettingsPresented }, set: { viewModel.isSettingsPresented = $0 })) {
                    AnalyticsSettingsSheet(
                        store: store,
                        apps: library.map { ($0, push.appName($0)) },
                        focus: viewModel.settingsFocus
                    ) { appID in
                        let message = await store.stop(for: appID, services: services.analytics)
                        viewModel.recompute()
                        return message
                    } onVendorNumberChanged: {
                        Task { await viewModel.vendorNumberChanged() }
                    }
                }
            } else {
                Color.clear
            }
        }
        .reportsPageAction(shownModel?.newLinkActionState ?? .hidden, for: .analytics)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("workspace.analytics")
        .task(id: app.id) { await start() }
        .onChange(of: navigator.refreshCount) {
            guard navigator.refreshes(.analytics, of: app.id) else { return }
            Task { await readAgain() }
        }
        .onChange(of: summaries.pricing[app.id]?.value) { configure() }
        .onChange(of: history.records) { configure() }
        // A version that went out is compared from then on.
        .onChange(of: versions?.released(for: app.id)) { viewModel?.recompute() }
        .onChange(of: navigator.requestedAnalyticsTab) { takeRequestedTab() }
        .onChange(of: navigator.intent) { takePageAction() }
        .onChange(of: session?.campaignLinkAccount) { _, account in viewModel?.links.account = account }
    }

    /// The kept model before `start()` has run, so a section read ahead (or
    /// opened before) shows its content from the first frame, not a
    /// skeleton.
    private var shownModel: AnalyticsViewModel? {
        viewModel ?? sectionModels?.keptModels(for: app.id)?.analytics
    }

    private func start() async {
        let kept = sectionModels?.models(for: app.id)
        // Read ahead in the background: show what that read found.
        await kept?.finishWarming(.analytics)
        guard !Task.isCancelled else { return }
        let model = kept?.analytics ?? AnalyticsViewModel(app: app, store: store, services: services.analytics)
        kept?.analytics = model
        model.keyID = session?.currentKeyID
        model.onWrite = { [history] record in history.add(record) }
        setUpLinks(model.links)
        model.recompute()
        viewModel = model
        configure()
        #if DEBUG
        let launch = AnalyticsDebugLaunch.pending
        launch?.apply(to: model)
        AnalyticsDebugLaunch.pending = nil
        if let action = launch?.follow {
            navigator.follow(action, origin: AnalyticsOrigin(appID: app.id, text: launch?.followText ?? "", tab: model.tab))
        }
        #endif
        // After a DEBUG scene's launch, so a tab asked for later (See
        // Stability on the Overview) wins over the scene's first tab.
        takeRequestedTab()
        await summaries.load(app)
        configure()
        async let refresh: Void = model.refresh()
        if kept?.needsLoad(.analytics, refreshCount: navigator.refreshCount) ?? true {
            await Self.readContext(model, services: services, versions: versions, into: kept, refreshCount: navigator.refreshCount)
        }
        await refresh
    }

    /// Refresh: the reports, and what the other sections know, whose stamp
    /// tells the window this section is read.
    private func readAgain() async {
        guard let viewModel else { return }
        let count = navigator.refreshCount
        async let refresh: Void = viewModel.refresh(force: true)
        await Self.readContext(viewModel, services: services, versions: versions, into: sectionModels?.models(for: app.id), refreshCount: count)
        await refresh
    }

    /// Reads what the other sections know into `model` (the store page
    /// first, which is quick, then prices and retention once Analytics is
    /// set up) and stamps `kept`, under the Refresh count the read started
    /// with, once the store page was read: a failed read is tried again
    /// the next time Analytics opens.
    static func readContext(
        _ model: AnalyticsViewModel, services: WorkspaceServices, versions: StoreVersionStore?, into kept: AppSectionModels?, refreshCount: Int
    ) async {
        if let fixed = services.analytics.fixedContext {
            model.setContext(fixed)
            kept?.didLoad(.analytics, refreshCount: refreshCount)
            return
        }
        let loader = AnalyticsContextLoader(services: services, versions: versions)
        let page = await loader.storePage(for: model.app)
        model.setContext(page)
        if model.setup == .ready {
            let priced = await loader.pricing(for: model.app, into: page)
            model.setContext(priced)
            await model.setContext(loader.screenshots(for: model.app, into: priced))
        }
        guard !Task.isCancelled, page != .empty else { return }
        kept?.didLoad(.analytics, refreshCount: refreshCount)
    }

    private func configure() {
        // Until Pricing has been read, assume a subscription: most apps
        // here sell one, and the steps say what's missing otherwise.
        let sells = summaries.pricing[app.id]?.value.map { $0.subscriptionCount > 0 } ?? true
        viewModel?.configure(sellsSubscriptions: sells, changes: ChangeLog.changes(for: app.id, in: history.records))
    }

    /// Campaign links (board 109): whose provider number they carry, and
    /// the product pages they can open, as the Product Pages section read
    /// them when that's fresh.
    private func setUpLinks(_ links: CampaignLinksModel) {
        links.account = session?.campaignLinkAccount
        links.vendorNumber = store.settings.vendorNumber.isEmpty ? nil : store.settings.vendorNumber
        links.readPages = { [app, services, navigator, sectionModels] in
            if let kept = sectionModels?.freshProductPages(app.id, refreshCount: navigator.refreshCount) { return kept.pages }
            return try await services.productPages.pages(for: app).pages
        }
    }

    /// The toolbar's New Link….
    private func takePageAction() {
        guard navigator.intent == .pageAction, let viewModel, viewModel.newLinkActionState.isEnabled,
              navigator.requestedAppID.map({ $0 == app.id }) ?? true else { return }
        navigator.consume(.pageAction)
        viewModel.links.startNewLink()
    }

    private func takeRequestedTab() {
        guard let tab = navigator.requestedAnalyticsTab, let viewModel else { return }
        navigator.requestedAnalyticsTab = nil
        if let pane = navigator.requestedSubscriptionsPane {
            navigator.requestedSubscriptionsPane = nil
            viewModel.subscriptionsPane = pane
        }
        if viewModel.tabs.contains(tab) { viewModel.tab = tab }
    }

    /// The version's card, and Pause Phased Release… while a phased
    /// release of it rolls out (read by the Overview and Release).
    private var stabilityRelease: StabilityReleaseActions {
        let release = sectionModels?.models(for: app.id).release
        return StabilityReleaseActions(
            phase: release?.phase,
            isPausing: release?.busyAction == .pause,
            openVersion: { navigator.openVersion(submitting: false) },
            pause: { Task { await release?.perform(.pause) } }
        )
    }

    /// The Overview's Rating: the App Store's average as Ratings & Reviews
    /// reads it (each storefront's answer is kept a day), and the written
    /// reviews by version.
    private var loadRating: (@MainActor () async -> OverviewRating?)? {
        guard let reviewsStore else { return nil }
        return { [app, services] in
            let archive = reviewsStore.archive(for: app.id)
            let summary = await RatingsSummary.summary(of: app, archive: archive, services: services.reviews)
            var rating = OverviewRating.make(
                average: summary.average, ratingCount: summary.ratingCount, reviews: archive.reviews, currentVersion: archive.currentVersion
            )
            rating.territories = summary.territories
            rating.missingCount = summary.missingCountries.count
            return rating
        }
    }

    private func waitingCount(_ finding: AnalyticsFinding) -> Int {
        changes.count(for: app.id, section: finding.area.section)
    }
}
