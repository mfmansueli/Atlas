//
//  PricingSectionView.swift
//  Atlas
//

import SwiftUI

/// The Subscription Pricing section of an app's workspace (⌘7): builds the
/// view model from the window's queue, modes and preferences, and connects
/// it to Refresh, workspace intents, Review & Push and the push history
/// Results read.
struct PricingSectionView: View {
    let app: StoreApp
    let services: any PricingServices
    let retention: any RetentionServices
    /// The app's own price and where it's sold.
    let appPriceAvailability: any AppPriceAvailabilityServices
    let promotedPurchases: any PromotedPurchasesServices

    @State private var viewModel: PricingViewModel?
    @State private var retentionModel: RetentionModel?
    /// The window's kept models; nil in previews without the main window.
    @Environment(WorkspaceSectionModels.self) private var sectionModels: WorkspaceSectionModels?
    @Environment(ChangeQueue.self) private var changes
    @Environment(PricingModeStore.self) private var modes
    @Environment(AppPreferences.self) private var preferences
    @Environment(WorkspaceNavigator.self) private var navigator
    @Environment(PushController.self) private var push
    @Environment(PushHistory.self) private var history
    @Environment(AppSummaryStore.self) private var summaries
    @Environment(AnalyticsStore.self) private var analytics: AnalyticsStore?
    @Environment(StoreVersionStore.self) private var versions: StoreVersionStore?
    @Environment(ClaudeCodeLauncher.self) private var launcher: ClaudeCodeLauncher?
    @Environment(MCPServerController.self) private var assistants: MCPServerController?
    @Environment(\.askCenterOverride) private var askCenterOverride
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            if let viewModel = shownModel, viewModel.page == .retention, let retentionModel = shownRetention {
                RetentionScreen(
                    model: retentionModel, pricing: viewModel,
                    saveRates: analytics.flatMap { RetentionReport.make($0.reports(for: retentionModel.app.id), days: 28) }
                ) {
                    navigator.openAnalytics(.subscriptions, pane: .retention, appID: retentionModel.app.id)
                }
            } else if let viewModel = shownModel {
                PricingScreen(viewModel: viewModel, defaultMode: preferences.defaultPricingMode)
            } else {
                // The product cards' shape while Pricing starts.
                VStack(spacing: Spacing.medium) {
                    ForEach(0..<3, id: \.self) { _ in SkeletonCard(lines: 2) }
                }
                .padding(.horizontal, Spacing.xLarge)
                .padding(.top, Spacing.large)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("workspace.subscriptionPricing")
        // Add Subscription… in the toolbar: off until the products are read.
        .reportsPageAction(shownModel?.pageActionState ?? .disabled(reason: nil), for: .subscriptionPricing)
        // Nothing read yet: a wait for Apple is told over the page.
        .preference(key: PageSkeletonKey.self, value: shownModel?.catalogState.isSettled != true)
        .task { await start() }
        .onChange(of: navigator.refreshCount) {
            guard navigator.refreshes(.subscriptionPricing, of: app.id) else { return }
            Task {
                await reload()
                await handlePendingIntent()
            }
        }
        .onChange(of: navigator.intent) {
            Task { await handlePendingIntent() }
        }
        // Pricing chosen again in the sidebar: back to the product cards.
        .onChange(of: navigator.sectionChosenAgainCount) {
            if navigator.section == .subscriptionPricing { viewModel?.showProductList() }
        }
        .onChange(of: preferences.commissionRate) { _, rate in
            Task { await viewModel?.setCommission(Commission(preferenceRate: rate)) }
        }
        .onChange(of: changes.changes(for: app.id, section: .subscriptionPricing)) { queueDidChange() }
        // The sidebar's and the Overview's Pricing count, as suggestions are
        // accepted, dismissed and restored here.
        .onChange(of: viewModel?.suggestionCount, initial: true) { _, count in
            if let count { summaries.setPricingSuggestionCount(count, for: app.id) }
        }
        .onChange(of: history.records.count) {
            viewModel?.resultsDidChange()
        }
    }

    /// The kept models before `start()` has run, so prices read ahead (or
    /// opened before) show from the first frame, not a skeleton.
    private var shownModel: PricingViewModel? {
        if let viewModel { return viewModel }
        guard let kept = sectionModels?.keptModels(for: app.id), kept.retention != nil, let model = kept.pricing, model.catalog != nil else { return nil }
        return model
    }

    private var shownRetention: RetentionModel? {
        retentionModel ?? sectionModels?.keptModels(for: app.id)?.retention
    }

    private func start() async {
        guard viewModel == nil else { return }
        let kept = sectionModels?.models(for: app.id)
        // Read ahead in the background: show what that read found.
        await kept?.finishWarming(.subscriptionPricing)
        guard !Task.isCancelled else { return }
        // The window keeps the models while other sections show: the
        // prices are there when the person comes back.
        if let model = kept?.pricing, let retentionModel = kept?.retention, model.catalog != nil {
            // On screen: Apple's price points the read-ahead left for later
            // are read now, whatever the quota.
            model.gridReadAhead = nil
            Task { await model.loadGrids() }
            self.retentionModel = retentionModel
            Self.attachAppPriceAvailability(to: model, services: appPriceAvailability, queue: changes, navigator: navigator)
            attachPromoted(to: model)
            viewModel = model
            attachAsk(to: model)
            // What changed while another section showed.
            queueDidChange()
            model.resultsDidChange()
            await model.setCommission(Commission(preferenceRate: preferences.commissionRate))
            if kept?.needsLoad(.subscriptionPricing, refreshCount: navigator.refreshCount) == true { await reload() }
            await handlePendingIntent()
            return
        }
        let model = PricingViewModel(
            app: app,
            services: services,
            queue: changes,
            modes: modes,
            commission: Commission(preferenceRate: preferences.commissionRate)
        )
        let retentionModel = RetentionModel(app: app, services: retention, queue: changes)
        Self.connect(model, retention: retentionModel, push: push, navigator: navigator, history: history, summaries: summaries)
        Self.attachAppPriceAvailability(to: model, services: appPriceAvailability, queue: changes, navigator: navigator)
        attachPromoted(to: model)
        #if DEBUG
        model.applyDebugOpening(from: services)
        #endif
        self.retentionModel = retentionModel
        viewModel = model
        attachAsk(to: model)
        kept?.pricing = model
        kept?.retention = retentionModel
        await Self.read(model, retention: nil, into: kept, refreshCount: navigator.refreshCount)
        #if DEBUG
        await model.applyDebugLaunch(from: services)
        await retentionModel.applyDebugLaunch(from: retention, pricing: model)
        model.appPriceAvailability?.applyDebugLaunch(from: appPriceAvailability)
        #endif
        await handlePendingIntent()
    }

    /// Lays the queue back onto the prices, the cards and Retention.
    private func queueDidChange() {
        viewModel?.matrix?.queueDidChange()
        viewModel?.productsQueueDidChange()
        viewModel?.refreshReviewShots()
        // Results' Waiting rows follow Review & Push.
        viewModel?.offerResults = nil
        viewModel?.promoted?.queueDidChange()
        retentionModel?.refresh()
    }

    /// ⌘R, after a push, or kept prices that got old: everything again.
    private func reload() async {
        guard let viewModel else { return }
        await Self.read(viewModel, retention: retentionModel, into: sectionModels?.models(for: app.id), refreshCount: navigator.refreshCount)
    }

    /// Connects new models to the window, as opening the section or
    /// reading it ahead makes them: a failed read's banner, Review & Push,
    /// the push history Results reads, and the sidebar's count, so it's the
    /// same number before Pricing is opened and after.
    static func connect(
        _ model: PricingViewModel, retention: RetentionModel, push: PushController, navigator: WorkspaceNavigator, history: PushHistory,
        summaries: AppSummaryStore
    ) {
        let appID = model.app.id
        model.onSuggestionCount = { [weak summaries] count in summaries?.setPricingSuggestionCount(count, for: appID) }
        model.onNotice = { [push] notice in push.report(notice) }
        model.onOpenReview = { [navigator] in navigator.isReviewPresented = true }
        model.pushRecords = { [history] in history.records(for: appID) }
        model.setup.transport = { [weak push] in push?.transport }
        retention.onOpenReview = { [navigator] in navigator.isReviewPresented = true }
    }

    /// Gives a model made without them (read ahead, or kept from before)
    /// the app's price and availability cards, connected to Review & Push.
    static func attachAppPriceAvailability(
        to model: PricingViewModel,
        services: any AppPriceAvailabilityServices,
        queue: ChangeQueue,
        navigator: WorkspaceNavigator
    ) {
        guard model.appPriceAvailability == nil else { return }
        let appModel = AppPriceAvailabilityModel(app: model.app, services: services, queue: queue)
        appModel.onOpenReview = { [navigator] in navigator.isReviewPresented = true }
        model.appPriceAvailability = appModel
        // Kept prices were read without them.
        if model.catalog != nil { Task { await appModel.load() } }
    }

    /// Reads the catalog and the default product's prices: the first time
    /// (`retention` nil, Retention reads itself when it shows), or again
    /// with Retention's messages and offers. Stamps `kept` once the catalog
    /// is read, so the kept model isn't read again until Refresh, a push
    /// or its age asks for it.
    static func read(_ model: PricingViewModel, retention: RetentionModel?, into kept: AppSectionModels?, refreshCount: Int) async {
        if let retention {
            await model.reload()
            if let catalog = model.catalog { await retention.load(subscriptions: RetentionSubscription.all(in: catalog)) }
        } else {
            await model.load()
        }
        await model.appPriceAvailability?.load()
        await model.promoted?.reloadIfLoaded()
        guard !Task.isCancelled, model.catalog != nil else { return }
        kept?.didLoad(.subscriptionPricing, refreshCount: refreshCount)
    }

    /// The Promoted page, connected to the assistant, the app's project and
    /// its version on the App Store.
    private func attachPromoted(to model: PricingViewModel) {
        guard model.promoted == nil else { return }
        let promoted = PromotedPurchasesModel(app: app, services: promotedPurchases, queue: changes)
        promoted.connect(to: model, versions: versions, launcher: launcher)
        promoted.client = { [assistants] in assistants?.clientTitle ?? MCPServerController.defaultClientTitle }
        promoted.startAsk = { [launcher, askCenterOverride, reduceMotion, app, weak promoted] ask, didNotStart in
            guard let launcher, let promoted else { return nil }
            return AssistantAskStarter.start(
                ask, app: app, client: promoted.client(), launcher: launcher, askCenter: askCenterOverride ?? .shared, reduceMotion: reduceMotion,
                didNotStart: didNotStart
            )
        }
        #if DEBUG
        promoted.applyDebugLaunch(from: promotedPurchases)
        #endif
        model.promoted = promoted
    }

    /// Make Review Screenshots… asks Claude Code like the toolbar does,
    /// or copies the request to paste.
    private func attachAsk(to model: PricingViewModel) {
        model.setup.startAsk = { [launcher, assistants, askCenterOverride, reduceMotion, navigator, app] prompt, purpose in
            let client = assistants?.clientTitle ?? MCPServerController.defaultClientTitle
            guard let launcher else { return nil }
            let ask = WorkspaceAutopilotAsk(
                purpose: purpose, prompt: prompt, subject: ReviewShotsAskPrompt.subject,
                done: String(localized: "\(client) is done. The review screenshots wait in Pricing.")
            )
            switch AssistantAskStarter.start(
                ask, app: app, client: client, launcher: launcher, askCenter: askCenterOverride ?? .shared, reduceMotion: reduceMotion
            ) {
            case .sent:
                return client
            case .copied:
                navigator.toast = WorkspaceToast(message: ToastMessage(text: AssistantAskStarter.copiedText(client: client)))
                return client
            case .busy:
                navigator.toast = WorkspaceToast(message: ToastMessage(text: AssistantAsk.busyTitle(client: client)))
                return nil
            }
        }
    }

    /// Handles the navigator's intent once prices are here, so “Apply
    /// Recommended Prices…” from the overview has a matrix to fill.
    private func handlePendingIntent() async {
        guard let viewModel, let intent = navigator.intent, viewModel.catalog != nil, !viewModel.isLoadingSheet else { return }
        // Analytics' Try an Offer Message…: Retention, with a new message.
        if intent == .newRetentionMessage, let retention = shownRetention {
            navigator.consume(intent)
            viewModel.page = .retention
            retention.startNewMessage()
            return
        }
        if await viewModel.handle(intent) { navigator.consume(intent) }
    }
}
