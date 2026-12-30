//
//  OffSaleNotice+Text.swift
//  Atlas
//

import Foundation

// What App Compliance and Next up say about a country Apple keeps the app
// off sale in: what happened, why in Apple's terms, and the countries.
extension OffSaleNotice {
    /// "Brazil", "Algeria and Qatar", "12 countries".
    var place: String {
        guard territoryIDs.count <= 2 else {
            return String(localized: "\(territoryIDs.count) countries", comment: "kind:other · where an app isn’t on sale, inside a sentence")
        }
        return territoryIDs.map(Self.name).formatted(.list(type: .and))
    }

    var title: String {
        isChinaGameNumber
            ? String(localized: "Game Approval Number · China mainland", comment: "kind:title · App Compliance card, a number games need")
            : String(localized: "Not on sale in \(place)", comment: "kind:title · an app Apple keeps off sale in some countries")
    }

    /// Next up's line, which has no China mainland row above it.
    var nextUpTitle: String {
        String(localized: "Not on sale in \(place)", comment: "kind:title · an app Apple keeps off sale in some countries")
    }

    func why(appName: String) -> String {
        switch reason {
        case .missingRating:
            String(localized: "Apple has no age rating for \(appName). Answer Age Rating to sell there.", comment: "kind:why · not on sale in some countries")
        case .gameNumberMissing:
            String(
                localized: "Apple needs an approval number and documents from China’s National Press and Publication Administration.",
                comment: "kind:why · a game not on sale in China mainland"
            )
        case .gameNumberUnverified:
            String(localized: "Apple hasn’t verified the approval number it has for \(appName).", comment: "kind:why · a game not on sale in China mainland")
        case .brazilTaxForm:
            String(localized: "Apple doesn’t have your Brazilian tax information. Add it in App Store Connect.", comment: "kind:why · not on sale in Brazil")
        case .brazilBettingLicense:
            String(
                localized: "Betting needs a Brazilian license. Add its details to App Review’s notes, with the documents as files.",
                comment: "kind:why · not on sale in Brazil"
            )
        case .koreaClassification:
            String(
                localized: "Apple needs the Rating Classification Number from Korea’s game rating committee (GRAC).",
                comment: "kind:why · not on sale in Korea"
            )
        default:
            restriction(appName: appName)
        }
    }

    /// What Apple doesn't sell there.
    private func restriction(appName: String) -> String {
        switch reason {
        case .ageRating:
            String(localized: "Apple doesn’t sell apps with \(appName)’s age rating there.", comment: "kind:why · not on sale in some countries")
        case .gambling:
            String(localized: "Apple doesn’t sell apps with gambling or contests there.", comment: "kind:why · not on sale in some countries")
        case .sexualContent:
            String(localized: "Apple doesn’t sell apps with sexual content or nudity there.", comment: "kind:why · not on sale in some countries")
        case .violence:
            String(localized: "Apple doesn’t sell apps with this much violence there.", comment: "kind:why · not on sale in some countries")
        case .substances:
            String(localized: "Apple doesn’t sell apps with alcohol, tobacco or drugs there.", comment: "kind:why · not on sale in some countries")
        case .frequentContent:
            String(localized: "Apple doesn’t sell apps with content marked Frequent in Age Rating there.", comment: "kind:why · not on sale in some countries")
        case .otherPlatformGames:
            String(localized: "Apple sells only iOS games there.", comment: "kind:why · not on sale in some countries")
        default:
            String(
                localized: "Apple’s API doesn’t say why. App Store Connect does: point at the country’s status.",
                comment: "kind:why · not on sale in some countries"
            )
        }
    }

    /// Every country, for a reason in more than two; nil when the title
    /// names them.
    var countryList: String? {
        guard territoryIDs.count > 2 else { return nil }
        return territoryIDs.map(Self.name).formatted(.list(type: .and))
    }
}
