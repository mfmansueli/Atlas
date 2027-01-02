//
//  AppleAdsGenre.swift
//  Atlas
//

import Foundation

/// The categories Apple Ads lists searched words for. They're fewer than the
/// App Store's: Productivity and Utilities are one, and Music, Weather and
/// others have no list.
/// https://developer.apple.com/documentation/apple-ads-platform-api/searchtermpopularityqueryrequest
///
/// `NEW_PUBLICATION` is left out: Apple doesn't say which category it is.
enum AppleAdsGenre: String, CaseIterable, Identifiable, Hashable, Sendable {
    case business = "BUSINESS"
    case education = "EDUCATION"
    case entertainment = "ENTERTAINMENT"
    case finance = "FINANCE"
    case foodAndDrink = "FOOD_DRINK"
    case games = "GAMES"
    case healthAndFitness = "HEALTH_FITNESS"
    case lifestyle = "LIFESTYLE"
    case photoAndVideo = "PHOTO_VIDEO"
    case productivityAndUtilities = "PRODUCTIVITY_UTILITIES"
    case shopping = "SHOPPING"
    case socialNetworking = "SOCIAL_NETWORKING"
    case sports = "SPORTS"
    case travel = "TRAVEL"

    var id: String { rawValue }

    /// The list of an App Store Connect category (`AppCategory.id`); nil
    /// when Apple Ads has none for it.
    init?(categoryID: String) {
        guard let genre = Self.allCases.first(where: { $0.categoryIDs.contains(categoryID) }) else { return nil }
        self = genre
    }

    /// The App Store's categories in this one.
    var categoryIDs: [String] {
        switch self {
        case .foodAndDrink: ["FOOD_AND_DRINK"]
        case .healthAndFitness: ["HEALTH_AND_FITNESS"]
        case .photoAndVideo: ["PHOTO_AND_VIDEO"]
        case .productivityAndUtilities: ["PRODUCTIVITY", "UTILITIES"]
        case .business, .education, .entertainment, .finance, .games, .lifestyle, .shopping, .socialNetworking, .sports, .travel: [rawValue]
        }
    }

    /// "Lifestyle"; "Productivity and Utilities" for the one that is two.
    var name: String {
        categoryIDs.compactMap { id in AppCategory.all.first { $0.id == id }?.name }.formatted(.list(type: .and))
    }

    /// Every list, by name.
    static var byName: [AppleAdsGenre] {
        allCases.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}
