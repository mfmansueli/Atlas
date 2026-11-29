//
//  ResultsFeedReader.swift
//  Atlas
//

import Foundation

/// Reads an app's Results from Atlas's stores (board 98): its pushes,
/// dated by the release store's live days, measured on the Analytics
/// data, with what the person kept and what can be put back. The Overview
/// card and the window's background check (notifications) share it.
@MainActor
struct ResultsFeedReader {
    var records: [PushRecord]
    var liveDates: ChangeLiveDates
    var analytics: AnalyticsStore?
    var decisions: ResultDecisionStore = .shared
    var push: PushController?

    /// The context Results counts with: which territories see which page.
    static func context(_ content: StorePageContent?) -> AnalyticsContext {
        guard let content else { return .empty }
        return AnalyticsContext(primaryLocale: content.primaryLocale, pageLocales: content.locales)
    }

    func dataset(for app: StoreApp) -> AnalyticsDataset? {
        guard let analytics, analytics.setup(for: app.id) == .ready else { return nil }
        return analytics.dataset(for: app, sellsSubscriptions: true)
    }

    func entries(for app: StoreApp, context: AnalyticsContext, now: Date = .now) -> [ResultEntry] {
        let changes = ChangeLog.changes(for: app.id, in: records, liveDates: liveDates)
        let restorable = push.map { push in
            Set(changes.filter { ResultRestorer.canRestore($0, records: records, push: push) }.map(\.id))
        } ?? []
        let input = ResultsFeedBuilder.Input(
            changes: changes, dataset: dataset(for: app), context: context, appName: app.name, now: now,
            kept: decisions.kept, restorable: restorable
        )
        return ResultsFeedBuilder.entries(input)
    }
}
