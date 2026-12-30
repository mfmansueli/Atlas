//
//  AgeRatingRegion.swift
//  Atlas
//

import Foundation

/// The countries whose age ratings differ from Apple's global ones
/// ("Age rating values with region-specific requirements for Australia,
/// Brazil, Korea and Vietnam"), in the order the page lists them.
enum AgeRatingRegion: String, CaseIterable, Identifiable, Hashable, Sendable {
    case australia
    case brazil
    case korea
    case vietnam

    var id: String { rawValue }

    /// App Store Connect's territory ID.
    var territoryID: String {
        switch self {
        case .australia: "AUS"
        case .brazil: "BRA"
        case .korea: "KOR"
        case .vietnam: "VNM"
        }
    }

    var title: String {
        switch self {
        case .australia: String(localized: "Australia")
        case .brazil: String(localized: "Brazil · self-rated")
        case .korea: String(localized: "Republic of Korea")
        case .vietnam: String(localized: "Vietnam", comment: "kind:label · a country in the age rating’s list")
        }
    }

    /// Apple's table for it.
    var table: AgeRatingTable {
        switch self {
        case .australia: .australia
        case .brazil: .brazil
        case .korea: .korea
        case .vietnam: .vietnam
        }
    }
}
