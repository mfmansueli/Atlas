//
//  OfferTile.swift
//  Atlas
//

import Foundation

/// One MetricTile of the trials card (README-DS §18.7): the metric, its
/// reading, and the hint under the value.
struct OfferTile: Identifiable, Hashable, Sendable {
    var metric: OfferMetric
    /// Nil when there's nothing to read yet (trial → paid before a trial ended).
    var reading: OfferReading?
    var hint: String?

    var id: String { metric.rawValue }

    var label: String { metric.label }
    var value: String { reading?.valueText ?? "—" }
    var valueIsWords: Bool { reading?.valueIsWords ?? false }
    var verdict: Verdict? { reading?.verdict }

    /// Shown with the verdict only.
    var howSure: HowSure? { verdict == nil ? nil : reading?.howSure }
}
