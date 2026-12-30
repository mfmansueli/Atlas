//
//  WayToPayPill.swift
//  Atlas
//

import Foundation

/// A way to pay's state in one or two words.
struct WayToPayPill: Hashable, Sendable {
    var text: String
    var style: PillStyle

    static var off: WayToPayPill {
        WayToPayPill(text: String(localized: "Off", comment: "kind:pill"), style: .neutral)
    }

    static var notPushed: WayToPayPill {
        WayToPayPill(text: String(localized: "Not pushed", comment: "kind:pill"), style: .accent)
    }

    static var live: WayToPayPill {
        WayToPayPill(text: String(localized: "On the App Store", comment: "kind:pill"), style: .ok)
    }

    /// "Changes Jan 15".
    static func changes(on day: String) -> WayToPayPill {
        WayToPayPill(text: String(localized: "Changes \(WaysToPayText.shortDay(day))", comment: "kind:pill · a day like Jan 15"), style: .accent)
    }
}
