//
//  OverviewSectionView+Facts.swift
//  Atlas
//

import Foundation
import SwiftUI

/// What the page is made of, from the stores the window keeps.
extension OverviewSectionView {
    /// The version on its way to the App Store, read by the main window.
    var release: ReleaseViewModel? {
        sectionModels?.models(for: app.id).release
    }

    /// The assistant's name in the page's words.
    var client: String {
        assistants.sessions.first?.displayName ?? MCPClientKind.claudeCode.title
    }

    var isLoading: Bool { release?.isReadingFirst == true }

    /// The page's one banner.
    var problem: OverviewProblem? {
        guard let release, let error = release.loadError else { return nil }
        return OverviewProblem(error: error, readAt: release.status == nil ? nil : release.loadedAt, now: release.now())
    }

    // MARK: - The version

    var versionContent: OverviewVersionContent? {
        guard let release else { return nil }
        let report = ReviewRiskCenter.shared.lastReport(for: app.id)
        let facts = OverviewVersionFacts(
            release: release, content: shownContent, report: report, fixed: OverviewFixedStore.shared.rows(for: app.id, report: report),
            isPutOff: { OverviewPutOffStore.shared.isPutOff($0, appID: app.id) },
            reading: launcher.latestRun(appID: app.id, purpose: RejectionAskPrompt.purpose), client: client
        )
        return facts.map { OverviewVersionBuilder(facts: $0).content() }
    }

    /// The newest version crashes clearly more than the one before.
    @ViewBuilder
    func stabilityAlert(isNarrow: Bool) -> some View {
        if let report = StabilityReport.make(analytics.reports(for: app.id), now: AnalyticsDay(analytics.now())), report.isWorse {
            StabilityAlertCard(
                report: report, phase: release?.phase, isPausing: release?.busyAction == .pause, isNarrow: isNarrow,
                onOpenStability: { navigator.openAnalytics(.stability, appID: app.id) },
                onPause: { Task { await release?.perform(.pause) } }
            )
        }
    }

    // MARK: - The numbers

    var resultEntries: [ResultEntry] {
        ResultsFeedReader(records: history?.records ?? [], liveDates: releases?.liveDates ?? .current, analytics: analytics, push: push)
            .entries(for: app, context: ResultsFeedReader.context(shownContent), now: analytics.now())
    }

    /// Nil until Apple's reports are asked for and have arrived: Analytics
    /// says how to turn them on.
    func numbersContent(_ results: [ResultEntry]) -> OverviewNumbersBuilder? {
        guard analytics.setup(for: app.id) == .ready else { return nil }
        let sells = (summaries.pricing[app.id]?.value?.subscriptionCount ?? 1) > 0
        let dataset = analytics.dataset(for: app, sellsSubscriptions: sells)
        return OverviewNumberFacts(dataset: dataset, results: results).map { OverviewNumbersBuilder(facts: $0, appName: app.name) }
    }

    // MARK: - When there's time

    private var plan: GrowPlan? {
        GrowPlanStore.shared.plan(for: app.id)
    }

    /// The plan's run ended without one: the list stays the one from before.
    var planProblem: String? {
        let run = launcher.latestRun(appID: app.id, purpose: .growPlan)
        guard case .failed = GrowPlanRunState.make(plan: plan, run: run, appName: app.name) else { return nil }
        return GrowPlanRunFailure.title
    }

    func laterContent(
        _ results: [ResultEntry], page: StorePageContent?, shownAbove: Set<OverviewRowContent.ID>
    ) -> OverviewLaterContent {
        let gatherer = NextUpGatherer(
            changes: changes, suggestions: suggestions, analytics: analytics, reviews: reviewsStore, isFree: pro?.isFree == true,
            offSale: OffSaleReader(summaries: summaries) { [sectionModels] in sectionModels?.models(for: $0).appInformation }.notices
        )
        var sections = NextUpGatherer.sectionCounts(counts)
        if complianceAnswers > 0 { sections[.appInformation] = complianceAnswers }
        let context = NextUpContext(
            appID: app.id, appName: app.name, primaryLocale: page?.primaryLocale.code, now: release?.now() ?? .now, version: release?.versionString,
            texts: page.map { page in Dictionary(page.locales.map { ($0.code, page.texts[$0] ?? [:]) }) { first, _ in first } }
        )
        let entries = NextUpBuilder.build(gatherer.whenYouHaveTime(for: app.id, sectionCounts: sections, results: results), context: context).entries
        return OverviewLaterBuilder.content(
            appName: app.name, entries: entries, plan: plan, follows: planCoordinator.follows(for: plan, changes: changes), shownAbove: shownAbove
        ) { OverviewPutOffStore.shared.isPutOff($0, appID: app.id) }
    }

    // MARK: - Doing it

    var planCoordinator: GrowPlanCoordinator {
        GrowPlanCoordinator(app: app, navigator: navigator, launcher: launcher, client: client, reduceMotion: reduceMotion)
    }

    var performer: OverviewPerformer {
        OverviewPerformer(
            app: app, navigator: navigator, changes: changes, suggestions: suggestions, analytics: analytics, workspace: assistants.workspace,
            release: release, plan: planCoordinator, sheets: sheets, results: resultEntries,
            questions: { [release] in
                release.map { OverviewVersionFacts.questions(release: $0) } ?? []
            },
            storePage: { [app, services, changes, versions, suggestions, summaries, sectionModels] in
                await sectionModels?.models(for: app.id).loadedStorePage {
                    StorePageViewModel(
                        app: app, services: services, queue: changes, versions: versions, suggestions: suggestions, summaries: summaries
                    )
                }
            },
            checkAgain: { await checkReviewRisks() }
        )
    }

    /// Apple's message goes to the assistant; where none can be asked, the
    /// question is copied to paste.
    func startsReading(_ message: String) {
        guard let release else { return }
        let ask = RejectionAskPrompt.ask(app: app.name, version: release.versionString, message: message)
        let outcome = AssistantAskStarter.start(
            ask, app: app, client: client, launcher: launcher, askCenter: .shared, reduceMotion: reduceMotion
        )
        switch outcome {
        case .sent: break
        case .copied: navigator.toast = WorkspaceToast(message: ToastMessage(text: AssistantAskStarter.copiedText(client: client)))
        case .busy: navigator.toast = WorkspaceToast(message: ToastMessage(text: AssistantAsk.busyTitle(client: client)))
        }
    }

    // MARK: - App Review risks

    /// A report older than this is read again when Overview opens.
    private static var reviewRiskMaximumAge: TimeInterval { 24 * 3600 }

    /// On opening when the last check is old, and after every Refresh.
    func checkReviewRisksIfOld() async {
        let center = ReviewRiskCenter.shared
        if navigator.refreshCount == 0, let checked = center.lastReport(for: app.id)?.checkedAt,
           center.now().timeIntervalSince(checked) < Self.reviewRiskMaximumAge
        {
            return
        }
        await checkReviewRisks()
    }

    func checkReviewRisks() async {
        let center = ReviewRiskCenter.shared
        guard let workspace = assistants.workspace, !center.checking.contains(app.id) else { return }
        let loader = ReviewRiskFactsLoader(
            services: workspace.services, changes: workspace.changes, versions: versions, apps: workspace.apps, launcher: launcher
        )
        await center.check(app, loader: loader, refresh: true)
    }
}
