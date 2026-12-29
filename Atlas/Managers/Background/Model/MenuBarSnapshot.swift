//
//  MenuBarSnapshot.swift
//  Atlas
//

import Foundation

/// Everything the menu bar's menu shows at one moment: what runs, what
/// needs the person, when Atlas last and next checks, and Review &
/// Push's count. `BackgroundWork` makes it; DEBUG scenes hand in canned
/// ones.
struct MenuBarSnapshot: Hashable, Sendable {
    var jobs: [BackgroundJob] = []
    var needs: [BackgroundNeed] = []
    /// "Last checked today at 18:20 · next check at 19:20".
    var checkLine: String
    var reviewPushCount = 0
    var isPaused = false
    /// Reply Automatically: nil when no app has it on, else whether every
    /// app that has it is paused (Pause Auto-Reply / Resume Auto-Reply).
    var autoReplyPaused: Bool?
    /// The key was refused or Apple can't be reached: what went wrong.
    var connectionProblem: String?
    /// Next up per app the account follows (board 97), apps with nothing
    /// too ("Nothing needs you").
    var nextUp: [MenuBarNextUpApp] = []
    /// On Free: "Bruma, Cue and 2 more · Pro".
    var nextUpProLine: String?

    /// Every app's Next up count, for the icon's dot and number.
    var nextUpCount: Int { nextUp.reduce(0) { $0 + $1.count } }

    /// The "Needs you" lines the menu shows: those Next up doesn't list
    /// already for the same app (its blocked version, replies, findings and
    /// suggestions).
    var shownNeeds: [BackgroundNeed] {
        let topics = Dictionary(nextUp.map { ($0.appID, $0.topics) }) { first, _ in first }
        return needs.filter { need in
            guard let topic = need.topic, let appID = need.destination.appID else { return true }
            return topics[appID]?.contains(topic) != true
        }
    }

    /// Whether the menu has Next up: not to say "Nothing needs you" under
    /// lines that do.
    var showsNextUp: Bool {
        !nextUp.isEmpty && (nextUpCount > 0 || shownNeeds.isEmpty)
    }

    var state: MenuBarIconState {
        MenuBarIconState.resolve(
            isWorking: !jobs.isEmpty, isPaused: isPaused, hasConnectionProblem: connectionProblem != nil, needsCount: needs.count
        )
    }

    /// The line above the check times when nothing runs: "Nothing
    /// running" when something waits, else "Everything is up to date".
    var quietTitle: String {
        if let connectionProblem { return connectionProblem }
        if isPaused { return String(localized: "Background work is paused") }
        return needs.isEmpty ? String(localized: "Everything is up to date") : String(localized: "Nothing running")
    }
}
