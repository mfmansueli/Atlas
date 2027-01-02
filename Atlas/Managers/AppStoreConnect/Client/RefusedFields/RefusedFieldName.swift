//
//  RefusedFieldName.swift
//  Atlas
//

import Foundation

/// The words Atlas uses for a field Apple refused: `contactPhone` is
/// "Phone", as the page that edits it says. A field it has no words for
/// stays in Details, with Apple's text.
enum RefusedFieldName {
    /// "Phone and Keywords": the fields Atlas has words for, each once, in
    /// Apple's order; nil without any.
    static func list(of fields: [String]) -> String? {
        var shown: [String] = []
        for name in fields.compactMap(name) where !shown.contains(name) {
            shown.append(name)
        }
        return shown.isEmpty ? nil : shown.formatted(.list(type: .and))
    }

    static func name(of field: String) -> String? {
        names[field]
    }

    private static let names: [String: String] = store.merging(review) { first, _ in first }
        .merging(products) { first, _ in first }
        .merging(other) { first, _ in first }

    /// The store page and App Information.
    private static let store: [String: String] = [
        "name": String(localized: "Name", comment: "kind:field-label"),
        "subtitle": String(localized: "Subtitle", comment: "kind:field-label"),
        "description": String(localized: "Description", comment: "kind:field-label"),
        "keywords": String(localized: "Keywords", comment: "kind:field-label"),
        "whatsNew": String(localized: "What’s New", comment: "kind:field-label"),
        "promotionalText": String(localized: "Promotional Text", comment: "kind:field-label"),
        "supportUrl": String(localized: "Support URL", comment: "kind:field-label"),
        "marketingUrl": String(localized: "Marketing URL", comment: "kind:field-label"),
        "privacyPolicyUrl": String(localized: "Privacy Policy URL", comment: "kind:field-label"),
        "privacyChoicesUrl": String(localized: "User Privacy Choices URL", comment: "kind:field-label"),
        "copyright": String(localized: "Copyright", comment: "kind:field-label"),
        "versionString": String(localized: "Version", comment: "kind:field-label"),
        "build": String(localized: "Build", comment: "kind:field-label"),
        "primaryCategory": String(localized: "Primary Category", comment: "kind:field-label"),
        "secondaryCategory": String(localized: "Secondary Category", comment: "kind:field-label"),
        "locale": String(localized: "Language", comment: "kind:field-label"),
        "primaryLocale": String(localized: "Language", comment: "kind:field-label"),
    ]

    /// App Review Information.
    private static let review: [String: String] = [
        "contactFirstName": String(localized: "First name", comment: "kind:field-label"),
        "contactLastName": String(localized: "Last name", comment: "kind:field-label"),
        "contactPhone": String(localized: "Phone", comment: "kind:field-label"),
        "contactEmail": String(localized: "Email", comment: "kind:field-label"),
        "demoAccountName": String(localized: "User name", comment: "kind:field-label"),
        "demoAccountPassword": String(localized: "Password", comment: "kind:field-label"),
        "demoAccountRequired": String(localized: "Sign-in required", comment: "kind:field-label"),
        "notes": String(localized: "Notes", comment: "kind:field-label · App Review Information"),
        "reviewNote": String(localized: "Notes", comment: "kind:field-label · App Review Information"),
    ]

    /// Subscriptions, in-app purchases, prices and offers.
    private static let products: [String: String] = [
        "referenceName": String(localized: "Reference name", comment: "kind:field-label"),
        "productId": String(localized: "Product ID", comment: "kind:field-label"),
        "subscriptionPeriod": String(localized: "Duration", comment: "kind:field-label"),
        "duration": String(localized: "Duration", comment: "kind:field-label"),
        "familySharable": String(localized: "Family Sharing", comment: "kind:field-label"),
        "groupLevel": String(localized: "Level", comment: "kind:field-label · a subscription's place in its group"),
        "subscriptionPricePoint": String(localized: "Price", comment: "kind:field-label"),
        "inAppPurchasePricePoint": String(localized: "Price", comment: "kind:field-label"),
        "appPricePoint": String(localized: "Price", comment: "kind:field-label"),
        "manualPrices": String(localized: "Price", comment: "kind:field-label"),
        "prices": String(localized: "Price", comment: "kind:field-label"),
        "territory": String(localized: "Countries or regions", comment: "kind:field-label"),
        "territories": String(localized: "Countries or regions", comment: "kind:field-label"),
        "availableTerritories": String(localized: "Countries or regions", comment: "kind:field-label"),
        "startDate": String(localized: "Start date", comment: "kind:field-label"),
        "endDate": String(localized: "End date", comment: "kind:field-label"),
        "offerCode": String(localized: "Offer code", comment: "kind:field-label"),
        "customCode": String(localized: "Offer code", comment: "kind:field-label"),
    ]

    /// Events, files and sales.
    private static let other: [String: String] = [
        "shortDescription": String(localized: "Short Description", comment: "kind:field-label"),
        "longDescription": String(localized: "Long Description", comment: "kind:field-label"),
        "badge": String(localized: "Badge", comment: "kind:field-label"),
        "priority": String(localized: "Priority", comment: "kind:field-label"),
        "purpose": String(localized: "Purpose", comment: "kind:field-label"),
        "deepLink": String(localized: "Deep link", comment: "kind:field-label"),
        "territorySchedules": String(localized: "Dates", comment: "kind:field-label"),
        "publishStartDate": String(localized: "Start date", comment: "kind:field-label"),
        "publishEndDate": String(localized: "End date", comment: "kind:field-label"),
        "fileName": String(localized: "File", comment: "kind:field-label"),
        "fileSize": String(localized: "File", comment: "kind:field-label"),
        "vendorNumber": String(localized: "Vendor number", comment: "kind:field-label"),
    ]
}
