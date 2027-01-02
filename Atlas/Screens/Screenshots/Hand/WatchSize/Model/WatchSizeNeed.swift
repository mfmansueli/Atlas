//
//  WatchSizeNeed.swift
//  Atlas
//

import Foundation

/// How many screenshots a new Apple Watch size needs: as many as each
/// language has now ("15 new screenshots to add · 5 in each of your 3
/// languages…").
struct WatchSizeNeed: Hashable, Sendable {
    /// Each language with Apple Watch screenshots of its own, and how many.
    var shares: [ScreenshotSizeSwap.Share]

    var count: Int { shares.reduce(0) { $0 + $1.count } }

    var title: String {
        switch count {
        case 0: String(localized: "No Apple Watch screenshots yet", comment: "kind:title · Apple Watch size")
        case 1: String(localized: "1 new screenshot to add", comment: "kind:title · Apple Watch size")
        default: String(localized: "\(count) new screenshots to add", comment: "kind:title · Apple Watch size")
        }
    }

    var detail: String {
        guard let first = shares.first else {
            return String(localized: "Add up to 10 in each language, all at this size.", comment: "kind:note · Apple Watch size")
        }
        let stay = String(localized: "The ones you have now stay on the App Store until you push.", comment: "kind:note · Apple Watch size")
        let each = shares.count == 1
            ? String(localized: "\(first.count) in \(first.locale.name).", comment: "kind:note · Apple Watch size, one language")
            : shares.allSatisfy { $0.count == first.count }
            ? String(localized: "\(first.count) in each of your \(shares.count) languages.", comment: "kind:note · Apple Watch size")
            : String(localized: "As many as you have now in your \(shares.count) languages.", comment: "kind:note · Apple Watch size")
        return "\(each) \(stay)"
    }
}
