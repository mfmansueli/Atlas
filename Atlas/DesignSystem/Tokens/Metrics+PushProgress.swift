//
//  Metrics+PushProgress.swift
//  Atlas
//

import CoreGraphics

/// README-DS §18.10: the rows of a push and the steps, countries and
/// languages under one that's open, the same as `design-tokens.json →
/// pushProgress`.
extension Metrics {
    /// The state's column at the start of a row, a step and a country.
    static let pushStateWidth: CGFloat = 18
    /// Between a row's state, its thumbnail and its title.
    static let pushRowSpacing: CGFloat = 10
    /// The chevron that opens a row or a step.
    static let pushChevron: CGFloat = 24
    /// A country's or language's column at its narrowest.
    static let pushPartMinWidth: CGFloat = 150
}
