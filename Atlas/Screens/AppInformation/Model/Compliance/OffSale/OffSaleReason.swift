//
//  OffSaleReason.swift
//  Atlas
//

import Foundation

/// Why Apple keeps an app off sale in a country the person chose, from the
/// `contentStatuses` of its availability there. The statuses the trader and
/// ICP Filing Number rows explain aren't here.
///
/// Apple's words for the main ones are in App Store Connect Help, "App and
/// submission statuses"; for the others the API gives only the name.
enum OffSaleReason: String, CaseIterable, Identifiable, Hashable, Sendable {
    case missingRating
    /// China mainland: games need an approval number.
    case gameNumberMissing
    case gameNumberUnverified
    case brazilTaxForm
    case brazilBettingLicense
    /// Korea: a Rating Classification Number from GRAC.
    case koreaClassification
    /// Apple's page shows the reason, the API doesn't.
    case unexplained
    case ageRating
    case gambling
    case sexualContent
    case violence
    case substances
    case frequentContent
    case otherPlatformGames

    var id: String { rawValue }

    init?(status: String) {
        let reason: Self? = switch status {
        case "MISSING_RATING": .missingRating
        case "MISSING_GRN": .gameNumberMissing
        case "UNVERIFIED_GRN": .gameNumberUnverified
        case "BRAZIL_REQUIRED_TAX_ID": .brazilTaxForm
        case "BRAZIL_GAMBLING_NOT_VERIFIED": .brazilBettingLicense
        case "CANNOT_SELL": .unexplained
        case "CANNOT_SELL_RESTRICTED_RATING", "CANNOT_SELL_SEVENTEEN_PLUS_APPS", "CANNOT_SELL_SEVENTEEN_PLUS_GAMES", "CANNOT_SELL_ADULT_ONLY":
            .ageRating
        case "CANNOT_SELL_NON_IOS_GAMES": .otherPlatformGames
        case "CANNOT_SELL_FREQUENT", "CANNOT_SELL_FREQUENT_INTENSE": .frequentContent
        default: nil
        }
        guard let found = reason ?? Self.named(status) else { return nil }
        self = found
    }

    /// The longer names, by what they're about: `CANNOT_SELL_FREQUENT_GAMBLING`,
    /// `CANNOT_SELL_CASINO_WITHOUT_GRAC`.
    private static func named(_ status: String) -> Self? {
        guard status.hasPrefix("CANNOT_SELL_") else { return nil }
        if status.hasSuffix("_WITHOUT_GRAC") { return .koreaClassification }
        if status.contains("SEXUAL") { return .sexualContent }
        if status.contains("VIOLENCE") { return .violence }
        if status.contains("ALCOHOL") { return .substances }
        if ["CASINO", "GAMBLING", "CONTESTS"].contains(where: status.contains) { return .gambling }
        return .unexplained
    }

    /// The person can do something about it: it leads the page and shows in
    /// Next up. The rest is what Apple doesn't sell there.
    var isYours: Bool {
        switch self {
        case .missingRating, .gameNumberMissing, .gameNumberUnverified, .brazilTaxForm, .brazilBettingLicense, .koreaClassification: true
        case .unexplained, .ageRating, .gambling, .sexualContent, .violence, .substances, .frequentContent, .otherPlatformGames: false
        }
    }

    /// The page of App Information where it's put right; nil when only App
    /// Store Connect has it.
    var page: AppInformationPage? {
        switch self {
        case .missingRating, .ageRating, .gambling, .sexualContent, .violence, .substances, .frequentContent: .ageRating
        case .brazilBettingLicense: .appReview
        default: nil
        }
    }
}
