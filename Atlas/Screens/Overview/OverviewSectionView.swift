//
//  OverviewSectionView.swift
//  Atlas
//

import SwiftUI

/// The landing page for the selected app (⌘1), README-DS §19. It answers,
/// in this order: can I submit, how is the app doing, what can I do when I
/// have time. Rows open in place; the only filled button is the version
/// card's.
struct OverviewSectionView: View {
    let app: StoreApp
    let services: any StorePageServices
    let reviews: any ReviewsServices
    /// App Compliance answers an assistant suggested.
    var complianceAnswers = 0
    /// The app's counts per section, for the lower list's section rows.
    var counts = SectionBadgeCounts()

    @Environment(AppSummaryStore.self) var summaries
    @Environment(ChangeQueue.self) var changes
    /// Every page's versions; nil in previews without the app's.
    @Environment(StoreVersionStore.self) var versions: StoreVersionStore?
    @Environment(WorkspaceNavigator.self) var navigator
    @Environment(MCPServerController.self) var assistants
    @Environment(FieldSuggestionStore.self) var suggestions
    @Environment(ClaudeCodeLauncher.self) var launcher
    @Environment(AnalyticsStore.self) var analytics
    @Environment(ReviewsStore.self) var reviewsStore
    @Environment(PushHistory.self) var history: PushHistory?
    @Environment(ReleaseStore.self) var releases: ReleaseStore?
    @Environment(PushController.self) var push: PushController?
    /// Nil in previews and scenes without the app's gate.
    @Environment(ProGate.self) var pro: ProGate?
    /// The window's kept models; nil in previews without the main window.
    @Environment(WorkspaceSectionModels.self) var sectionModels: WorkspaceSectionModels?
    @Environment(\.accessibilityReduceMotion) var reduceMotion

    @State private var content: StorePageContent?
    /// One row is open at a time.
    @State var openRow: OverviewRowContent.ID?
    @State var showsEveryRow = false
    @State private var isNarrow = false
    @State var sheets = OverviewSheets()
    /// What Suggest Everything covers, once it's read.
    @State private var everythingScope: SuggestEverythingScope?
    @State private var position = ScrollPosition(edge: .top)

    var body: some View {
        ScrollView {
            page
                .padding(EdgeInsets(
                    top: Spacing.xSmall, leading: Spacing.xLarge, bottom: Metrics.overviewPageBottom, trailing: Spacing.xLarge
                ))
                .frame(maxWidth: Metrics.overviewPageWidth + 2 * Spacing.xLarge)
                .frame(maxWidth: .infinity)
        }
        .scrollPosition($position)
        .onGeometryChange(for: Bool.self) { $0.size.width < Metrics.overviewNarrowWidth } action: { isNarrow = $0 }
        .leavesChatRoom()
        .accessibilityIdentifier("workspace.overview")
        .modifier(OverviewSheetsPresenter(sheets: sheets, performer: performer, reading: startsReading))
        .modifier(OverviewReleaseConfirmation(release: release))
        .modifier(OverviewSuggestEverythingStarter(app: app, scope: $everythingScope))
        .task(id: app.id) { await summaries.load(app) }
        .task(id: app.id) { await reviewsStore.refreshIfStale(app, services: reviews) }
        .task(id: RiskKey(appID: app.id, refresh: navigator.refreshCount)) { await checkReviewRisksIfOld() }
        .task(id: ContentKey(appID: app.id, refresh: navigator.refreshCount)) { await loadContent() }
        .task(id: navigator.versionRequest) { await answerVersionRequest() }
        .task(id: release?.phase) { await release?.readAppInformationIfNeeded() }
        .onChange(of: app.id) {
            openRow = nil
            showsEveryRow = false
        }
        #if DEBUG
        .task { await debugActions() }
        #endif
    }

    // MARK: - The page

    private var page: some View {
        VStack(alignment: .leading, spacing: Spacing.large) {
            if let problem {
                OverviewProblemBanner(problem: problem) { navigator.refresh() }
            }
            if isLoading {
                OverviewSkeleton()
            } else {
                let version = versionContent
                let entries = resultEntries
                if let version { versionCard(version) }
                if problem == nil { stabilityAlert(isNarrow: isNarrow) }
                OverviewSuggestEverythingSlot(app: app, scope: everythingScope)
                numbers(entries)
                later(entries, shownAbove: Set(version?.groups.flatMap(\.rows).map(\.id) ?? []))
            }
        }
    }

    private func versionCard(_ version: OverviewVersionContent) -> some View {
        OverviewVersionCard(
            content: version, isNarrow: isNarrow, isBusy: release?.busyAction != nil,
            error: release?.actionError, openRow: $openRow,
            onButton: { performer.perform($0) }, onRow: { performer.perform($0) }, onPutOff: { putOff($0) },
            notice: {
                if let release, let proposal = release.waitingProposal {
                    ReleaseProposalBanner(viewModel: release, proposal: proposal) { navigator.openSubmit($0) }
                        .padding(.top, Spacing.medium)
                }
            }
        )
        .tourTip(.startHere, arrowEdge: .top)
    }

    @ViewBuilder
    private func numbers(_ results: [ResultEntry]) -> some View {
        if let content = numbersContent(results) {
            OverviewNumbersSection(
                appName: app.name, period: content.period, tiles: content.tiles, watchLine: OverviewWatchLine.text(results), isNarrow: isNarrow
            ) { navigator.openAnalytics($0, appID: app.id) }
        }
    }

    @ViewBuilder
    private func later(_ results: [ResultEntry], shownAbove: Set<OverviewRowContent.ID>) -> some View {
        let content = laterContent(results, page: shownContent, shownAbove: shownAbove)
        let stopped = planProblem
        if !content.isEmpty || stopped != nil {
            OverviewLaterSection(
                content: content, isNarrow: isNarrow, planProblem: problem == nil ? stopped : nil, showsAll: $showsEveryRow, openRow: $openRow,
                onPerform: { performer.perform($0) }, onPutOff: { putOff($0) }, onTryPlanAgain: { planCoordinator.start() }
            )
        }
    }

    private func putOff(_ row: OverviewRowContent) {
        openRow = nil
        performer.putOff(row)
    }

    /// The sidebar's version footer was clicked: its card shows, and once
    /// the version is read, what the button says happens.
    private func answerVersionRequest() async {
        guard let request = navigator.versionRequest else { return }
        withAnimation(reduceMotion ? nil : MotionTiming.base.animation) { position.scrollTo(edge: .top) }
        while isLoading {
            try? await Task.sleep(for: .milliseconds(100))
            guard !Task.isCancelled else { return }
        }
        navigator.versionRequest = nil
        switch request.action {
        case .answer: performer.perform(OverviewVersionButton.Action.answerQuestions)
        case .release: performer.perform(OverviewVersionButton.Action.release(.releaseNow))
        case .submit, .fix, nil: break
        }
    }

    // MARK: - The app's page

    private struct ContentKey: Hashable {
        var appID: StoreApp.ID
        var refresh: Int
    }

    private struct RiskKey: Hashable {
        var appID: StoreApp.ID
        var refresh: Int
    }

    /// The page before `loadContent()` has run: the kept one, so nothing
    /// jumps on the first frame.
    var shownContent: StorePageContent? {
        content ?? sectionModels?.keptModels(for: app.id)?.overviewContent
    }

    /// The one the window kept from the last time Overview showed, read
    /// again after Refresh, a push or when old.
    private func loadContent() async {
        let kept = sectionModels?.models(for: app.id)
        // Read ahead in the background: show what that read found.
        await kept?.finishWarming(.overview)
        guard !Task.isCancelled else { return }
        let refreshCount = navigator.refreshCount
        if let kept, let page = kept.overviewContent {
            content = page
            guard kept.needsLoad(.overview, refreshCount: refreshCount) else { return }
        }
        let loaded = await Self.readContent(for: app, services: services, versions: versions, into: kept, refreshCount: refreshCount)
        guard !Task.isCancelled else { return }
        content = loaded ?? content
    }
}
