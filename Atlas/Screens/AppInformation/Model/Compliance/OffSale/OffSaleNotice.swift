//
//  OffSaleNotice.swift
//  Atlas
//

import Foundation

/// The countries where one reason keeps the app off sale.
struct OffSaleNotice: Identifiable, Hashable, Sendable {
    let reason: OffSaleReason
    /// App Store Connect's territory IDs, by country name.
    let territoryIDs: [String]

    var id: String { reason.rawValue }

    /// China mainland's missing or unverified approval number: it shows with
    /// China mainland's other rows.
    var isChinaGameNumber: Bool {
        [.gameNumberMissing, .gameNumberUnverified].contains(reason) && territoryIDs == [ComplianceRegion.chinaMainland]
    }

    /// Every reason among the countries the person sells in, the person's
    /// own first.
    static func notices(in content: ComplianceContent) -> [OffSaleNotice] {
        var territories: [OffSaleReason: [String]] = [:]
        for territory in content.territories ?? [] where territory.isSold {
            for reason in reasons(in: territory) { territories[reason, default: []].append(territory.territoryID) }
        }
        return OffSaleReason.allCases.compactMap { reason in
            territories[reason].map { ids in
                OffSaleNotice(reason: reason, territoryIDs: ids.sorted { name($0).localizedStandardCompare(name($1)) == .orderedAscending })
            }
        }
    }

    private static func reasons(in territory: ComplianceTerritory) -> Set<OffSaleReason> {
        var reasons = Set(territory.statuses.compactMap(OffSaleReason.init(status:)))
        // Vietnam's game license has its own row.
        if territory.territoryID == ComplianceRegion.vietnam { reasons.subtract([.gameNumberMissing, .gameNumberUnverified]) }
        // Apple adds CANNOT_SELL to the status that explains it.
        let isExplained = reasons.count > 1 || !territory.statuses.isDisjoint(with: ComplianceContent.explainedElsewhere)
        if isExplained { reasons.remove(.unexplained) }
        return reasons
    }

    static func name(_ territoryID: String) -> String {
        TerritoryCatalog.standard.territory(alpha3: territoryID)?.name ?? territoryID
    }
}
