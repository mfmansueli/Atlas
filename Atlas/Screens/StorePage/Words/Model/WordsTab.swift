//
//  WordsTab.swift
//  Atlas
//

import Foundation

/// Check Words' two tabs, under the Keywords card both share.
enum WordsTab: String, CaseIterable, Identifiable, Hashable, Sendable {
    /// What Apple's public search shows for the words already there.
    case yours
    /// What Apple Ads suggests (README-DS §36).
    case ideas

    var id: String { rawValue }

    var title: String {
        switch self {
        case .yours: String(localized: "Your Words", comment: "kind:tab · Check Words")
        case .ideas: String(localized: "Ideas from Apple", comment: "kind:tab · Check Words, what Apple Ads suggests")
        }
    }
}
