//
//  SourceInCountry.swift
//  Atlas
//

import Foundation

/// One App Store source in one country, as Apple's rows name both.
struct SourceInCountry: Hashable, Sendable, Comparable {
    var source: String
    /// ISO alpha-2; "" when Apple didn't say.
    var territory: String

    init(source: String, territory: String) {
        self.source = source
        self.territory = territory
    }

    init(_ fact: EngagementFact) {
        self.init(source: fact.source, territory: fact.territory)
    }

    static func < (lhs: SourceInCountry, rhs: SourceInCountry) -> Bool {
        (lhs.source, lhs.territory) < (rhs.source, rhs.territory)
    }

    var countryName: String { AnalyticsDataset.territoryName(territory) }
}
