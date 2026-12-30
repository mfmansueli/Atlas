//
//  Metrics+WaysToPay.swift
//  Atlas
//

import CoreGraphics

/// README-DS §26 (board 112): Ways to Pay's tables, fields and the monthly
/// price's range, the same as `design-tokens.json → waysToPay`.
extension Metrics {
    static let payTableRowHeight: CGFloat = 32
    /// A row with a field in it.
    static let payFieldRowHeight: CGFloat = 42
    static let payFieldHeight: CGFloat = 26
    /// The month's price in the country it's set in.
    static let payPriceFieldWidth: CGFloat = 120
    /// A price inside a table.
    static let payTableFieldWidth: CGFloat = 90
    static let paySeatsFieldWidth: CGFloat = 54
    /// The column of a step's remove button.
    static let payRemoveColumnWidth: CGFloat = 24
    /// Apple's range for the monthly price.
    static let payRangeTrack: CGFloat = 6
    static let payRangeKnob: CGFloat = 14
    static let payRangeHeight: CGFloat = 22
    /// Where to offer it: the sheet.
    static let payCountriesSheetWidth: CGFloat = 520
    /// Its list of countries, which fits an 860 × 560 window.
    static let payCountriesListHeight: CGFloat = 160
    static let payConfirmationSheetWidth: CGFloat = 420
    static let payStartsPopoverWidth: CGFloat = 300
    /// Change Country…: the list under the search field.
    static let payCountryListHeight: CGFloat = 260
    /// Narrower than this, a card's buttons go under its title.
    static let payTitleMinWidth: CGFloat = 280
    /// The same for the sentence beside Add to Review & Push.
    static let paySummaryMinWidth: CGFloat = 200
    /// Why a country's price can't be set, in Prices by Country.
    static let payStopNoteWidth: CGFloat = 320
}
