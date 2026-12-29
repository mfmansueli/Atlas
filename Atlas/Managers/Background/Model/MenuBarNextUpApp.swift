//
//  MenuBarNextUpApp.swift
//  Atlas
//

import Foundation

/// One app's Next up in the menu bar's menu (boards 97 and 103): how many
/// things wait and the first three, each opening Atlas at its place.
struct MenuBarNextUpApp: Identifiable, Hashable, Sendable {
    static let shownCount = 3

    var appID: StoreApp.ID
    var appName: String
    var count: Int
    /// The first `shownCount`, ranked.
    var entries: [NextUpEntry]
    /// What all of its items are about, so "Needs you" doesn't repeat them.
    var topics: Set<NextUpTopic>

    var id: StoreApp.ID { appID }

    /// How many wait behind the first `shownCount`: "Show 5 More".
    var hiddenCount: Int { count - entries.count }

    /// Its first item stops the version from going to App Review.
    var blocksAppReview: Bool { entries.first?.impact == .blocksAppReview }

    init(appID: StoreApp.ID, appName: String, snapshot: NextUpSnapshot) {
        self.appID = appID
        self.appName = appName
        count = snapshot.count
        entries = snapshot.prefix(Self.shownCount)
        topics = Set(NextUpTopic.allCases.filter { topic in snapshot.entries.contains { topic.covers(entryID: $0.id) } })
    }

    /// The apps with something waiting, the one whose first item matters
    /// most first; apps that matter the same stay in the library's order.
    static func byUrgency(_ apps: [MenuBarNextUpApp]) -> [MenuBarNextUpApp] {
        NextUpImpact.allCases.flatMap { impact in apps.filter { $0.entries.first?.impact == impact } }
    }

    /// "Alba, 8 things, the first blocks App Review", for VoiceOver.
    var accessibilityText: String {
        let things = count == 1
            ? String(localized: "\(appName), 1 thing", comment: "kind:accessibility-label · menu bar, an app in Next up")
            : String(localized: "\(appName), \(count) things", comment: "kind:accessibility-label · menu bar, an app in Next up")
        guard blocksAppReview else { return things }
        return things + ", " + String(localized: "the first blocks App Review", comment: "kind:accessibility-label · Next up card")
    }

    /// One line for every app with nothing: "Nothing needs you" when that's
    /// all of them, else "Cue, Tempo and 2 more: nothing needs you".
    static func idleLine(_ names: [String], isEveryApp: Bool) -> String? {
        guard let apps = list(names) else { return nil }
        return isEveryApp
            ? String(localized: "Nothing needs you", comment: "kind:empty-title · Next up")
            : String(localized: "\(apps): nothing needs you", comment: "kind:hint · menu bar, the apps with an empty Next up")
    }

    /// "Next up · 10 things".
    static func header(count: Int) -> String {
        count == 1
            ? String(localized: "Next up · 1 thing", comment: "kind:section-title · menu bar")
            : String(localized: "Next up · \(count) things", comment: "kind:section-title · menu bar")
    }

    /// "Bruma, Cue and 2 more · Pro": the apps Free doesn't follow.
    static func proLine(_ names: [String]) -> String? {
        list(names).map { String(localized: "\($0) · Pro", comment: "kind:hint · menu bar, Next up on Free") }
    }

    /// "Bruma", "Bruma and Cue", "Bruma, Cue and 2 more".
    private static func list(_ names: [String]) -> String? {
        guard let first = names.first else { return nil }
        let shown = names.prefix(2).joined(separator: ", ")
        return switch names.count {
        case 1: first
        case 2: names.formatted(.list(type: .and))
        default: String(localized: "\(shown) and \(names.count - 2) more", comment: "kind:other · menu bar, a list of apps")
        }
    }

    /// "Atlas, 8 things need you", the icon's VoiceOver label.
    static func accessibilityText(count: Int) -> String {
        count == 1
            ? String(localized: "Atlas, 1 thing needs you", comment: "kind:accessibility-label · menu bar icon")
            : String(localized: "Atlas, \(count) things need you", comment: "kind:accessibility-label · menu bar icon")
    }
}
