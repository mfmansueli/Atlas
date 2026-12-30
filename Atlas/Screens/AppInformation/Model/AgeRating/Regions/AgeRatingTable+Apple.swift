//
//  AgeRatingTable+Apple.swift
//  Atlas
//

import Foundation

// Apple's tables, in Apple's order. Two lines of Apple's page need a
// choice:
// - Brazil lists "Infrequent guns or other weapons" twice, under Violence in
//   A10 and among A16's Capabilities. Frequent ones are A12, so A10 it is.
// - "Social media disabled for users under 13" isn't in the global table:
//   it changes nothing there.
extension AgeRatingTable {
    /// "These ratings apply to all regions that don't have any additional
    /// regional requirements."
    static let global = AgeRatingTable(rows: [
        Row(title: "4+", apiValue: "FOUR_PLUS", standsFor: .fourPlus, entries: [
            .yes(.parentalControls), .yes(.ageAssurance), .yes(.userGeneratedContent), .yes(.messaging), .yes(.sharedLocation),
            .yes(.advertising), .infrequent(.contests),
        ]),
        Row(title: "9+", apiValue: "NINE_PLUS", standsFor: .ninePlus, entries: [
            .infrequent(.profanity), .infrequent(.horror), .yes(.wellness), .infrequent(.matureThemes), .infrequent(.cartoonViolence),
            .infrequent(.weapons), .yes(.lootBoxes),
        ]),
        Row(title: "13+", apiValue: "THIRTEEN_PLUS", standsFor: .thirteenPlus, entries: [
            .yes(.socialMedia), .frequent(.profanity), .frequent(.horror), .infrequent(.substances), .infrequent(.medical),
            .infrequent(.sexualContent), .frequent(.cartoonViolence), .infrequent(.realisticViolence), .frequent(.weapons),
            .infrequent(.simulatedGambling), .frequent(.contests),
        ]),
        Row(title: "16+", apiValue: "SIXTEEN_PLUS", standsFor: .sixteenPlus, entries: [
            .yes(.webAccess), .frequent(.medical), .frequent(.matureThemes),
        ]),
        Row(title: "18+", apiValue: "EIGHTEEN_PLUS", standsFor: .eighteenPlus, entries: [
            .frequent(.substances), .yes(.datingAndRelationships), .frequent(.sexualContent), .frequent(.realisticViolence), .yes(.gambling),
            .frequent(.simulatedGambling),
        ]),
        Row(title: String(localized: "Unrated"), apiValue: "UNRATED", standsFor: .unrated, entries: [
            .infrequent(.graphicSexualContent), .frequent(.graphicSexualContent), .infrequent(.graphicViolence), .frequent(.graphicViolence),
        ]),
    ])

    /// "Only the age rating values listed below differ from the age rating
    /// values."
    static let australia = AgeRatingTable(rows: [
        Row(title: "16+", apiValue: "SIXTEEN_PLUS", entries: [.yes(.lootBoxes)]),
        Row(title: "R 18+", apiValue: "EIGHTEEN_PLUS", entries: [.infrequent(.simulatedGambling)]),
    ])

    /// Self-rated apps. An official rating by Brazil's Ministry of Justice
    /// replaces it.
    static let brazil = AgeRatingTable(rows: [
        Row(title: "AL", apiValue: "L", standsFor: .fourPlus, entries: [.yes(.parentalControls), .yes(.ageAssurance)]),
        Row(title: "A6", apiValue: "SIX_PLUS", entries: [
            .yes(.userGeneratedContent), .infrequent(.cartoonViolence), .infrequent(.contests),
        ]),
        Row(title: "A10", apiValue: "TEN_PLUS", standsFor: .ninePlus, entries: [
            .infrequent(.profanity), .infrequent(.horror), .yes(.wellness), .infrequent(.weapons),
        ]),
        Row(title: "A12", apiValue: "TWELVE_PLUS", entries: [
            .yes(.advertising), .yes(.messaging), .frequent(.profanity), .infrequent(.medical), .infrequent(.matureThemes),
            .infrequent(.sexualContent), .frequent(.cartoonViolence), .infrequent(.realisticViolence), .frequent(.weapons),
            .infrequent(.simulatedGambling),
        ]),
        Row(title: "A14", apiValue: "FOURTEEN_PLUS", standsFor: .thirteenPlus, entries: [.frequent(.horror), .infrequent(.substances)]),
        Row(title: "A16", apiValue: "SIXTEEN_PLUS", standsFor: .sixteenPlus, entries: [
            .yes(.webAccess), .yes(.socialMedia), .yes(.socialMediaAgeRestricted), .yes(.sharedLocation), .frequent(.substances),
            .frequent(.medical),
        ]),
        Row(title: "A18", apiValue: "EIGHTEEN_PLUS", standsFor: .eighteenPlus, entries: [
            .yes(.datingAndRelationships), .frequent(.matureThemes), .frequent(.sexualContent), .frequent(.realisticViolence), .yes(.gambling),
            .frequent(.simulatedGambling), .yes(.lootBoxes),
        ]),
    ])

    static let korea = AgeRatingTable(rows: [
        Row(title: String(localized: "All"), apiValue: "ALL", standsFor: .fourPlus, entries: [
            .yes(.parentalControls), .yes(.ageAssurance), .yes(.userGeneratedContent), .yes(.messaging), .yes(.sharedLocation),
            .yes(.advertising), .infrequent(.horror), .yes(.wellness), .infrequent(.cartoonViolence), .infrequent(.weapons),
            .infrequent(.contests), .yes(.lootBoxes),
        ]),
        Row(title: "12+", apiValue: "TWELVE_PLUS", standsFor: .thirteenPlus, entries: [
            .infrequent(.profanity), .frequent(.profanity), .frequent(.horror), .infrequent(.substances), .infrequent(.medical),
            .infrequent(.matureThemes), .frequent(.matureThemes), .infrequent(.sexualContent), .frequent(.cartoonViolence),
            .infrequent(.realisticViolence), .frequent(.weapons), .infrequent(.simulatedGambling),
        ]),
        Row(title: "15+", apiValue: "FIFTEEN_PLUS", standsFor: .sixteenPlus, entries: [
            .yes(.webAccess), .yes(.socialMedia), .yes(.socialMediaAgeRestricted), .frequent(.medical),
        ]),
        Row(title: "19+", apiValue: "NINETEEN_PLUS", standsFor: .eighteenPlus, entries: [
            .frequent(.substances), .yes(.datingAndRelationships), .frequent(.sexualContent), .frequent(.realisticViolence),
            .frequent(.simulatedGambling),
        ]),
    ])

    static let vietnam = AgeRatingTable(rows: [
        Row(title: "00+", apiValue: "ZERO_ZERO", standsFor: .fourPlus, entries: [
            .yes(.parentalControls), .yes(.ageAssurance), .yes(.userGeneratedContent), .yes(.messaging), .yes(.sharedLocation),
            .yes(.advertising), .infrequent(.contests),
        ]),
        Row(title: "12+", apiValue: "TWELVE_PLUS", standsFor: .ninePlus, entries: [
            .infrequent(.profanity), .frequent(.profanity), .infrequent(.horror), .frequent(.horror), .infrequent(.substances),
            .infrequent(.medical), .yes(.wellness), .infrequent(.matureThemes), .infrequent(.sexualContent), .infrequent(.cartoonViolence),
            .frequent(.cartoonViolence), .infrequent(.weapons), .frequent(.contests), .yes(.lootBoxes),
        ]),
        Row(title: "16+", apiValue: "SIXTEEN_PLUS", standsFor: .sixteenPlus, entries: [
            .yes(.webAccess), .yes(.socialMedia), .yes(.socialMediaAgeRestricted), .frequent(.medical), .frequent(.matureThemes),
            .infrequent(.realisticViolence), .frequent(.weapons), .infrequent(.simulatedGambling),
        ]),
        Row(title: "18+", apiValue: "EIGHTEEN_PLUS", standsFor: .eighteenPlus, entries: [
            .frequent(.substances), .yes(.datingAndRelationships), .frequent(.sexualContent), .frequent(.realisticViolence),
            .frequent(.simulatedGambling), .yes(.gambling),
        ]),
    ])
}
