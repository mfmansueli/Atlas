//
//  TwoPathSource.swift
//  Atlas
//

import Foundation

/// Where a download started, as By source groups Apple's Source Type
/// (board 95). Search and Browse have impressions; App Referrer and Web
/// Referrer start at the page, so they never have a rate per impression.
enum TwoPathSource: Int, CaseIterable, Hashable, Sendable, Comparable {
    case search
    case appReferrer
    case browse
    case webReferrer
    /// Institutional, App Clip and what Apple didn't name.
    case other

    /// Apple's Source Type, as the parser spells it.
    init(apple name: String) {
        switch name {
        case "App Store Search": self = .search
        case "App Store Browse": self = .browse
        case "App Referrer": self = .appReferrer
        case "Web Referrer": self = .webReferrer
        default: self = .other
        }
    }

    var name: String {
        switch self {
        case .search: String(localized: "Search", comment: "kind:label · Analytics By source")
        case .browse: String(localized: "Browse", comment: "kind:label · Analytics By source")
        case .appReferrer: String(localized: "App Referrer", comment: "kind:label · Analytics By source")
        case .webReferrer: String(localized: "Web Referrer", comment: "kind:label · Analytics By source")
        case .other: String(localized: "Other sources", comment: "kind:label · Analytics By source")
        }
    }

    /// The line under the name.
    var detail: String? {
        switch self {
        case .appReferrer: String(localized: "Links in other apps", comment: "kind:hint · Analytics By source")
        case .other: String(localized: "Institutional, App Clip", comment: "kind:hint · Analytics By source")
        case .search, .browse, .webReferrer: nil
        }
    }

    /// The identifier part, "search".
    var key: String {
        switch self {
        case .search: "search"
        case .browse: "browse"
        case .appReferrer: "appReferrer"
        case .webReferrer: "webReferrer"
        case .other: "other"
        }
    }

    static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}
