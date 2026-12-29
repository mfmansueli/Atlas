//
//  ChangeDecisionCard.swift
//  Atlas
//

import SwiftUI

/// A change that did worse asks for a decision where its numbers are: keep
/// it, or go back to the one before. Nothing shows once it's decided, or
/// when there's nothing to decide.
struct ChangeDecisionCard: View {
    let app: StoreApp
    let change: MeasuredChange
    let context: AnalyticsContext

    @Environment(ChangeQueue.self) private var changes
    @Environment(WorkspaceNavigator.self) private var navigator
    @Environment(AnalyticsStore.self) private var analytics: AnalyticsStore?
    @Environment(ReleaseStore.self) private var releases: ReleaseStore?
    @Environment(PushHistory.self) private var history: PushHistory?
    @Environment(PushController.self) private var push: PushController?
    @State private var restoring: ResultRestorePlan?

    private let decisions = ResultDecisionStore.shared

    var body: some View {
        if let entry, entry.needsDecision {
            Card(padding: Spacing.medium) {
                Text(String(localized: "Keep this change?", comment: "kind:card-title · After Changes, a change that did worse"))
                    .atlasTextStyle(.headline)
                    .accessibilityAddTraits(.isHeader)
                Text(entry.why)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
                FlowLayout(spacing: Spacing.small) {
                    Button(String(localized: "Keep", comment: "kind:button · Results, a worse change")) { decisions.keep(change.id) }
                        .secondaryButton()
                        .accessibilityIdentifier("analytics.changes.keep")
                    if entry.canRestore {
                        Button(String(localized: "Restore…", comment: "kind:button · Results, a worse change")) {
                            restoring = ResultRestorePlan(change: change, appName: app.name)
                        }
                        .rowActionButton()
                        .accessibilityIdentifier("analytics.changes.restore")
                    }
                }
            }
            .accessibilityIdentifier("analytics.changes.decision")
            .sheet(item: $restoring) { plan in
                ResultRestoreSheet(plan: plan, restore: restore)
            }
        }
    }

    private var entry: ResultEntry? {
        ResultsFeedReader(
            records: history?.records ?? [], liveDates: releases?.liveDates ?? .current, analytics: analytics, decisions: decisions, push: push
        )
        .entries(for: app, context: context, now: analytics?.now() ?? .now)
        .first { $0.id == change.id }
    }

    private func restore() {
        guard let push else { return }
        let records = history?.records ?? []
        Task {
            guard let message = await ResultRestorer.restore(change, records: records, push: push, queue: changes) else { return }
            decisions.keep(change.id)
            navigator.toast = WorkspaceToast(message: message)
        }
    }
}
