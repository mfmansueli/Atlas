//
//  MenuBarNextUpApp.swift
//  Atlas
//

import Foundation

/// One app's Next up in the menu bar's menu (board 97): how many things
/// wait and the first three, each opening Atlas at its place.
struct MenuBarNextUpApp: Identifiable, Hashable, Sendable {
    static let shownCount = 3

    var appID: StoreApp.ID
    var appName: String
    var count: Int
    /// The first `shownCount`, ranked.
    var entries: [NextUpEntry]

    var id: StoreApp.ID { appID }

    init(appID: StoreApp.ID, appName: String, snapshot: NextUpSnapshot) {
        self.appID = appID
        self.appName = appName
        count = snapshot.count
        entries = snapshot.prefix(Self.shownCount)
    }

    /// "Next up · 10 things".
    static func header(count: Int) -> String {
        count == 1
            ? String(localized: "Next up · 1 thing", comment: "kind:section-title · menu bar")
            : String(localized: "Next up · \(count) things", comment: "kind:section-title · menu bar")
    }

    /// "Bruma, Cue and 2 more · Pro": the apps Free doesn't follow.
    static func proLine(_ names: [String]) -> String? {
        guard let first = names.first else { return nil }
        let shown = names.prefix(2).joined(separator: ", ")
        let apps = switch names.count {
        case 1: first
        case 2: names.formatted(.list(type: .and))
        default: String(localized: "\(shown) and \(names.count - 2) more", comment: "kind:other · menu bar, apps Free doesn’t follow")
        }
        return String(localized: "\(apps) · Pro", comment: "kind:hint · menu bar, Next up on Free")
    }

    /// "Atlas, 8 things need you", the icon's VoiceOver label.
    static func accessibilityText(count: Int) -> String {
        count == 1
            ? String(localized: "Atlas, 1 thing needs you", comment: "kind:accessibility-label · menu bar icon")
            : String(localized: "Atlas, \(count) things need you", comment: "kind:accessibility-label · menu bar icon")
    }
}
