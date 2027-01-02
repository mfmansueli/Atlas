//
//  PageTestCard.swift
//  Atlas
//

import Foundation

/// One card of the page test: the page now or a version, with how many
/// people see it and what's different.
struct PageTestCard: Hashable, Identifiable {
    enum Icon: Hashable {
        /// The app's own.
        case app
        case named(String, template: String?)
        /// An image chosen on this Mac.
        case file(URL)
    }

    /// The screenshots a card has room for.
    static let shownShots = 3

    let id: String
    var title: String
    /// In percent of the page's visitors.
    var share: Double
    /// "New screenshots and icon".
    var caption: String
    var icon = Icon.app
    var shots: [PageTestShot] = []
    /// Why the test can't start with it.
    var problem: String?
    var isPageNow = false

    /// "Version B, 25 percent of people, new screenshots and icon", or what
    /// keeps it from starting.
    var spoken: String {
        if let problem {
            return String(localized: "\(title) can’t start. \(problem)", comment: "kind:accessibility-label · page test, “Version B can’t start. This icon…”")
        }
        let people = String(
            localized: "\(title), \(PageTestShare.number(share)) percent of people", comment: "kind:accessibility-label · page test, “Version B, 25 percent of people”"
        )
        return isPageNow ? people : "\(people), \(caption.prefix(1).localizedLowercase + caption.dropFirst())"
    }
}
