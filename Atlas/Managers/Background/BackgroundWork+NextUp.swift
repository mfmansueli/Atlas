//
//  BackgroundWork+NextUp.swift
//  Atlas
//

import Foundation

// Next up in the menu bar (board 97): each followed app's ranked list,
// read from the same stores as the Overview's, with what the last check
// saw of a version that can't be submitted. On Free it follows the chosen
// app; the others are named as Pro.
extension BackgroundWork {
    /// The apps Next up follows: every one on Pro, the free app on Free.
    var nextUpApps: [StoreApp] {
        guard isFree() else { return library }
        guard let freeID = freeAppID() else { return Array(library.prefix(1)) }
        return library.filter { $0.id == freeID }
    }

    var nextUp: [MenuBarNextUpApp] {
        let gatherer = NextUpGatherer(
            changes: changes, suggestions: suggestions, analytics: analytics, reviews: reviews, isFree: isFree(), offSale: offSale
        )
        return nextUpApps.map { app in
            let blocked = releases.snapshot(for: app.id)?.phase == .prepare
                ? watch.blockedVersion(for: app.id).map { NextUpGatherer.Blocked(versionString: $0.versionString, blockers: $0.blockers) }
                : nil
            let snapshot = gatherer.snapshot(for: app, primaryLocale: nil, blocked: blocked, deadline: ageRatingDeadline(app.id), now: now())
            return MenuBarNextUpApp(appID: app.id, appName: app.name, snapshot: snapshot)
        }
    }

    /// On Free with more apps: "Bruma, Cue and 2 more · Pro".
    var nextUpProLine: String? {
        guard isFree() else { return nil }
        let followed = Set(nextUpApps.map(\.id))
        return MenuBarNextUpApp.proLine(library.filter { !followed.contains($0.id) }.map(\.name))
    }

    /// Every followed app's count, for the icon.
    var nextUpCount: Int { nextUp.reduce(0) { $0 + $1.count } }
}
