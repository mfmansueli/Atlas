//
//  AppleAdsGenreTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Which of Apple Ads' lists an App Store category has.
@Suite("AppleAdsGenre")
struct AppleAdsGenreTests {
    @Test(arguments: [
        ("LIFESTYLE", AppleAdsGenre.lifestyle), ("FOOD_AND_DRINK", .foodAndDrink), ("PHOTO_AND_VIDEO", .photoAndVideo),
        ("PRODUCTIVITY", .productivityAndUtilities), ("UTILITIES", .productivityAndUtilities), ("GAMES", .games),
    ])
    func aCategoryHasItsList(category: String, genre: AppleAdsGenre) {
        #expect(AppleAdsGenre(categoryID: category) == genre)
    }

    @Test(arguments: ["MUSIC", "WEATHER", "NEWS", "BOOKS", "", "lifestyle"])
    func othersHaveNone(category: String) {
        #expect(AppleAdsGenre(categoryID: category) == nil)
    }

    @Test func everyListNamesCategoriesTheAppStoreHas() {
        let known = Set(AppCategory.all.map(\.id))
        for genre in AppleAdsGenre.allCases {
            #expect(!genre.name.isEmpty, "\(genre)")
            #expect(genre.categoryIDs.allSatisfy(known.contains), "\(genre)")
        }
        #expect(AppleAdsGenre.lifestyle.name == "Lifestyle")
        #expect(AppleAdsGenre.byName.count == AppleAdsGenre.allCases.count)
        #expect(AppleAdsGenre.byName.first == .business)
    }
}
