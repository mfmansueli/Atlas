//
//  KeyLimit.swift
//  Atlas
//

import Foundation

/// One thing the person's own key does or doesn't do (README-DS §27.3).
/// Apple documents only what fails for sales, finance and provisioning, so
/// that's all this says; every other page is decided by Apple's answer
/// when it opens.
struct KeyLimit: Hashable, Identifiable, Sendable {
    var title: String
    var detail: String
    var works: Bool

    var id: String { title }

    static var working: [KeyLimit] {
        [
            KeyLimit(
                title: String(localized: "Texts, screenshots, pages, events and reviews", comment: "kind:label · what your own key does"),
                detail: String(localized: "Whatever your role can change in App Store Connect.", comment: "kind:description · what your own key does"),
                works: true
            ),
        ]
    }

    static var missing: [KeyLimit] {
        [
            KeyLimit(
                title: String(localized: "Sales, proceeds and subscribers", comment: "kind:label · what your own key can’t read"),
                detail: String(localized: "Analytics shows visits and downloads without them.", comment: "kind:description · what your own key can’t read"),
                works: false
            ),
            KeyLimit(
                title: String(localized: "Results of a price change", comment: "kind:label · what your own key can’t read"),
                detail: String(localized: "Price suggestions use purchasing power only.", comment: "kind:description · what your own key can’t read"),
                works: false
            ),
        ]
    }
}
