//
//  CountryPriceHistogram+Balloon.swift
//  Atlas
//

import Foundation

/// The tooltip over one $5 of the histogram: how many countries have a price
/// there today and, with suggestions, how many they would put there. The
/// chart's own line marks the US base price.
extension CountryPriceHistogram {
    func balloon(_ step: Step) -> ChartBalloonText {
        let rows = step.suggested.map { suggested in
            [
                ChartBalloonRow(name: Series.now.title, value: step.now.formatted(), fill: PriceLevel.histogramNow),
                ChartBalloonRow(name: Series.suggested.title, value: suggested.formatted(), fill: PriceLevel.histogramSuggested),
            ]
        }
        return ChartBalloonText(title: step.label, value: Self.countriesText(step.now), rows: rows ?? [])
    }

    private static func countriesText(_ count: Int) -> String {
        count == 1 ? String(localized: "1 country", comment: "kind:label") : String(localized: "\(count) countries", comment: "kind:label")
    }
}
