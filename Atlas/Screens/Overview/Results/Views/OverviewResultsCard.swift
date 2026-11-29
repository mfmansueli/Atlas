//
//  OverviewResultsCard.swift
//  Atlas
//

import SwiftUI

/// Results for the app the Overview shows (board 98): each change pushed
/// from Atlas, read for 28 days from the day it went live, with Keep and
/// Restore… when it's worse. Restore only queues the old value in Review
/// & Push.
struct OverviewResultsCard: View {
    let app: StoreApp
    let content: StorePageContent?

    @Environment(WorkspaceNavigator.self) private var navigator
    @Environment(ChangeQueue.self) private var changes
    @Environment(ReleaseStore.self) private var releases: ReleaseStore?
    @Environment(PushHistory.self) private var history: PushHistory?
    @Environment(AnalyticsStore.self) private var analytics: AnalyticsStore?
    @Environment(PushController.self) private var push: PushController?
    @State private var detail: ResultEntry?
    @State private var restoring: ResultRestorePlan?

    private let decisions = ResultDecisionStore.shared

    var body: some View {
        ResultsCardContent(state: state, actions: actions, tryAgain: { navigator.refresh() })
            .sheet(item: $detail) { entry in
                ResultDetailSheet(entry: entry, series: series(for: entry), appName: app.name, actions: actions)
            }
            .sheet(item: $restoring) { plan in
                ResultRestoreSheet(plan: plan) { restore(plan.change) }
            }
    }

    private var reader: ResultsFeedReader {
        ResultsFeedReader(
            records: history?.records ?? [], liveDates: releases?.liveDates ?? .current, analytics: analytics, decisions: decisions, push: push
        )
    }

    private var context: AnalyticsContext { ResultsFeedReader.context(content) }

    private var state: ResultsCardState {
        let entries = reader.entries(for: app, context: context)
        switch analytics?.activity(for: app.id) ?? .idle {
        case .loading where entries.isEmpty:
            return .loading
        case let .failed(message):
            let shown = reader.dataset(for: app)?.through?.date ?? .now
            return .failed(entries, shownDay: shown, details: message)
        default:
            return .ready(entries)
        }
    }

    private func series(for entry: ResultEntry) -> ResultSeries? {
        guard let result = entry.result, let dataset = reader.dataset(for: app) else { return nil }
        return ResultSeries.make(result, dataset: dataset, context: context)
    }

    private var actions: ResultRowActions {
        ResultRowActions(
            keep: { decisions.keep($0.id) },
            restore: { restoring = ResultRestorePlan(change: $0.change, appName: app.name) },
            details: { detail = $0 },
            submit: { navigator.openVersion(submitting: true) },
            showOthers: { navigator.openAnalytics(.afterChanges, appID: app.id) },
            openPricing: { navigator.open(.subscriptionPricing, intent: .showResults, appID: app.id) }
        )
    }

    private func restore(_ change: MeasuredChange) {
        guard let push else { return }
        let records = history?.records ?? []
        Task {
            guard let message = await ResultRestorer.restore(change, records: records, push: push, queue: changes) else { return }
            decisions.forget(change.id)
            navigator.toast = WorkspaceToast(message: message)
        }
    }
}
