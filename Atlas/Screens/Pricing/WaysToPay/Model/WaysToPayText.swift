//
//  WaysToPayText.swift
//  Atlas
//

import Foundation

/// Sentences Ways to Pay and Review & Push share.
enum WaysToPayText {
    /// "January 15, 2027", in GMT as App Store Connect gives the day.
    static func longDay(_ day: String) -> String {
        AnalyticsDay(iso: day)?.date.formatted(longStyle) ?? day
    }

    /// "January 15".
    static func day(_ day: String) -> String {
        AnalyticsDay(iso: day)?.date.formatted(dayStyle) ?? day
    }

    /// "Jan 15".
    static func shortDay(_ day: String) -> String {
        AnalyticsDay(iso: day)?.date.formatted(shortStyle) ?? day
    }

    static func place(_ territoryID: String) -> String {
        TerritoryCatalog.standard.territory(alpha3: territoryID)?.name ?? territoryID
    }

    /// "the United States", "Germany": the country inside a sentence.
    static func sentencePlace(_ territoryID: String) -> String {
        guard let territory = TerritoryCatalog.standard.territory(alpha3: territoryID) else { return territoryID }
        return StoreCountryName.phrase(territory.name, regionCode: territory.alpha2)
    }

    /// The same where a sentence starts: "The United States has a new price".
    static func startingPlace(_ territoryID: String) -> String {
        let place = sentencePlace(territoryID)
        return place.prefix(1).uppercased() + place.dropFirst()
    }

    /// Under new prices that wait in Review & Push.
    static var notPushedNote: String {
        String(localized: "You can still edit it. After you push, Apple only lets you cancel it.", comment: "kind:hint")
    }

    /// Under new prices App Store Connect has for a later day.
    static var scheduledNote: String {
        String(localized: "Apple can’t edit a price that’s scheduled. To change it, cancel and schedule a new one.", comment: "kind:hint")
    }

    /// The first seat's row.
    static var theFirst: String { String(localized: "The first", comment: "kind:label · the first seat of a group") }

    /// The countries a table shows before Show All, when it's offered there.
    static let shownFirst = ["DEU", "GBR", "BRA", "JPN", "FRA", "CAN", "AUS", "ITA", "ESP", "MEX", "KOR", "IND"]

    /// `shownFirst`, then by name.
    static func ordered(_ territoryIDs: Set<String>) -> [String] {
        let first = shownFirst.filter(territoryIDs.contains)
        return first + territoryIDs.subtracting(first).sorted { place($0) < place($1) }
    }

    static func currency(_ territoryID: String) -> CurrencyFormat {
        CurrencyFormat.forCurrency(TerritoryCatalog.standard.territory(alpha3: territoryID)?.currencyCode ?? "USD")
    }

    /// "173 countries", "1 country".
    static func countries(_ count: Int) -> String {
        count == 1
            ? String(localized: "1 country", comment: "kind:label")
            : String(localized: "\(count) countries", comment: "kind:label")
    }

    /// "2, 10 and 50".
    static func seats(_ steps: [GroupPriceStep]) -> String {
        steps.map { String($0.fromSeats) }.formatted(.list(type: .and).locale(Locale(identifier: "en_GB")))
    }

    /// "2 to 9", "50 or more": the seats a step's price is for.
    static func range(from: Int, next: Int?) -> String {
        guard let next else { return String(localized: "\(from) or more", comment: "kind:label · seats of a group price step") }
        return next - from <= 1 ? String(from) : String(localized: "\(from) to \(next - 1)", comment: "kind:label · seats of a group price step")
    }

    /// "−10%", how much less than the first seat.
    static func lessThanFirst(_ price: Decimal, first: Decimal) -> String {
        guard first > 0 else { return "—" }
        return PricingText.signedPercent(Int(((price / first - 1).doubleValue * 100).rounded()))
    }

    private static func style(_ base: Date.FormatStyle) -> Date.FormatStyle {
        var style = base
        style.locale = Locale(identifier: "en_US")
        style.timeZone = .gmt
        return style
    }

    private static let longStyle = style(Date.FormatStyle().year().month(.wide).day())
    private static let dayStyle = style(Date.FormatStyle().month(.wide).day())
    private static let shortStyle = style(Date.FormatStyle().month(.abbreviated).day())
}
