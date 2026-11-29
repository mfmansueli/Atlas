//
//  MainWindowBackground+Results.swift
//  Atlas
//

import AppKit

// Results' notifications (board 98): a change's first reading after a full
// week live and its final one on day 28, through Atlas's notifier, each
// once. While Atlas's window is in front the Overview says it, so the
// notice is only marked as sent. The first pass marks what's already due
// without posting, so an update doesn't send a backlog.
extension MainWindowBackground {
    static let sentResultNoticesKey = "results.notices.sent"

    func postResultNotices(defaults: UserDefaults = .standard, notifier: AtlasNotifier = .shared, now: Date = .now) {
        let isFirstPass = defaults.object(forKey: Self.sentResultNoticesKey) == nil
        var sent = Set(defaults.stringArray(forKey: Self.sentResultNoticesKey) ?? [])
        let reader = ResultsFeedReader(records: pushRecords(), liveDates: releases.liveDates, analytics: analytics)
        let inFront = NSApp.isActive && NSApp.windows.contains { $0.isMainWindow && $0.isVisible }
        for app in library.apps {
            let context = ResultsFeedReader.context(watchSources.keptModels(app.id)?.overviewContent)
            for notice in ResultNotice.due(reader.entries(for: app, context: context, now: now), appName: app.name, sent: sent) {
                sent.insert(notice.identifier)
                guard !isFirstPass, !inFront else { continue }
                notifier.post(notice.notifierKind, title: notice.title, body: notice.body, identifier: notice.identifier)
            }
        }
        defaults.set(sent.sorted(), forKey: Self.sentResultNoticesKey)
    }
}
