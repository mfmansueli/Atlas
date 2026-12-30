//
//  DebugAppInformationContent+OffSale.swift
//  Atlas
//

#if DEBUG
import Foundation

/// Lumen Journal where Apple doesn't sell it, though the person chose every
/// country.
extension DebugAppInformationContent {
    static var complianceOffSale: ComplianceContent {
        let statuses: [String: Set<String>] = [
            ComplianceRegion.chinaMainland: ["CANNOT_SELL", "MISSING_GRN"],
            "BRA": ["CANNOT_SELL", "BRAZIL_REQUIRED_TAX_ID"],
            "SAU": ["CANNOT_SELL", "CANNOT_SELL_RESTRICTED_RATING"],
            "KWT": ["CANNOT_SELL", "CANNOT_SELL_RESTRICTED_RATING"],
            "QAT": ["CANNOT_SELL", "CANNOT_SELL_RESTRICTED_RATING"],
        ]
        return ComplianceContent(territories: TerritoryCatalog.standard.territories.map { territory in
            ComplianceTerritory(
                id: availabilityID(territory.id), territoryID: territory.id, isAvailable: true, statuses: statuses[territory.id] ?? ["AVAILABLE"]
            )
        })
    }
}
#endif
