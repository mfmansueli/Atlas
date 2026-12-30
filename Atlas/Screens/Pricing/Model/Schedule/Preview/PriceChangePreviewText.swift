//
//  PriceChangePreviewText.swift
//  Atlas
//

import Foundation

/// The line under a price group's schedule in Review & Push: what the
/// people subscribed now pay, and where, from Apple's preview. "Existing
/// subscribers keep their price in 120 countries or regions and pay less in
/// Brazil."
enum PriceChangePreviewText {
    /// Up to this many countries are named; more are counted.
    private static let namedCountries = 2

    /// `keepsCurrentPrice` is the group's schedule: whether they keep what
    /// they pay where it goes up.
    static func line(for types: [String: PriceChangePreviewType], keepsCurrentPrice: Bool) -> String? {
        var parts: [String] = []
        var hasUnit = false
        for type in PriceChangePreviewType.allCases {
            let ids = types.filter { $0.value == type }.keys.sorted()
            guard !ids.isEmpty else { continue }
            let place = place(ids, withUnit: !hasUnit)
            if ids.count > namedCountries { hasUnit = true }
            parts.append(part(type, in: place, keepsCurrentPrice: keepsCurrentPrice))
        }
        guard !parts.isEmpty else { return nil }
        let list = parts.formatted(.list(type: .and))
        return String(localized: "Existing subscribers \(list).", comment: "kind:hint · Price group in Review & Push: “Existing subscribers pay less in Brazil.”")
    }

    private static func part(_ type: PriceChangePreviewType, in place: String, keepsCurrentPrice: Bool) -> String {
        switch type {
        case .increase where keepsCurrentPrice:
            String(localized: "keep their price in \(place)", comment: "kind:hint · Follows “Existing subscribers”")
        case .increase:
            String(localized: "pay more in \(place)", comment: "kind:hint · Follows “Existing subscribers”")
        case .decrease:
            String(localized: "pay less in \(place)", comment: "kind:hint · Follows “Existing subscribers”")
        case .mixed:
            String(localized: "pay more or less by seats in \(place)", comment: "kind:hint · Follows “Existing subscribers”, prices for groups")
        case .noChange:
            String(localized: "pay the same in \(place)", comment: "kind:hint · Follows “Existing subscribers”")
        }
    }

    /// "Brazil and India", "120 countries or regions", then "41".
    private static func place(_ ids: [String], withUnit: Bool) -> String {
        guard ids.count > namedCountries else {
            return ids.map(name).formatted(.list(type: .and))
        }
        let count = ids.count.formatted()
        return withUnit ? String(localized: "\(count) countries or regions", comment: "kind:hint · A count of countries") : count
    }

    private static func name(_ id: String) -> String {
        id == "USA" ? String(localized: "the United States") : TerritoryCatalog.standard.territory(alpha3: id)?.name ?? id
    }
}
