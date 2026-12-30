//
//  GetPricesTool.swift
//  Atlas
//

import Foundation

/// `get_prices`: an app's pricing mode, and for each product (or one) every
/// territory's price, proceeds, suggestion and queued price.
struct GetPricesTool: MCPTool {
    static let hint = """
    Each territory: `territory` (App Store Connect's three-letter code), `name`, `region`, `currency`, `price` \
    (today's customer price, tax included), `usd` (about that many US dollars, at ExchangeRate-API's daily rates) and \
    `proceeds` (what the developer receives at the commission set in Atlas, after tax), in that currency. \
    `setBy` is how it's set: basePrice, automatic (Apple's price, which follows the base price), setByYou or \
    acceptedSuggestion; `automaticPrice` is Apple's automatic price where today's differs. `suggested` and \
    `reason` appear only when the app shows suggestions and the suggestion differs from today's price; \
    `dismissed` means the person dismissed it, so don't propose it again. `queued` is a price waiting in Review \
    & Push (`queuedAutomatic` when it's Apple's automatic price) and `queuedBy` who proposed it; `alternative` \
    is another assistant's or the person's competing version. `scheduled` ({price, startDate}) is a price App Store \
    Connect already has for a later day: `price` stays until then, nothing is suggested there, a new price takes its \
    place, and proposing today's price takes it away (then `cancelsScheduled` is true while it waits). `monthlyPlan` \
    is the monthly payment where people can also pay for a year monthly; every other price is the one paid all at \
    once, and 12 payments must stay between it and 1.5 times it. `groupPrices` ([{fromSeats, price}]) are the lower \
    prices of extra seats: a new price takes them along, and one at or under the first step is refused; an empty list \
    means they change on a later day or couldn't be read. Change both with propose_ways_to_pay. Prices \
    must be one of Apple's price points: use get_price_points, then propose_prices (one country, a list, or \
    territories such as "europe", "suggested" or "all"). \
    `howSure` is how sure Atlas is of a price there ({level, word, confidence 1–3, reason}): Not very sure on \
    purchasing power alone (no sales, an approximate or old index, Apple's points not read yet), Fairly sure with \
    300 page views and 10 trials in 90 days in the country or its region, Sure after an earlier change there with \
    a clear result or a price test that included it (a test elsewhere in its region is only Fairly sure); \
    propose_prices refuses a higher confidence. `evidence` has the sales Atlas reads: days90 and days28 (pageViews, \
    downloads, starts, trialStarts, paidStarts, proceedsUSD; `days` is how many days Apple's reports really cover, \
    fewer for a new app, so quote that number, not 90 or 28; `conversion` is starts per download, or per page view \
    when `conversionOf` says pageViews), `borrowedFrom` the region a thin \
    country borrows from, `earlierChange` the 28 days either side of the last change. With include: `index` \
    (basis, source, label, edition, dataYear, method exact or fallback, trust exact, fallback, approximate, stale \
    or missing, factor), `exchangeRate` (perDollar, on exchangeRates' date) and `grid` (real: Apple's own points, \
    readAt, suggestedPoint's customerPrice and proceeds). Each product's `trust`: `sales` (availability \
    available, noSalesYet, roleCannotRead, turnedOff or notRead, the line Atlas shows, readThrough), \
    `suggestions`, the suggestions' traffic-weighted `howSure`, or `matchLine` when none.
    """

    let definition = MCPToolDefinition(
        name: "get_prices",
        title: "Get prices",
        description: """
        Reads an app's subscription and in-app purchase prices in every territory: today's price and proceeds, \
        Atlas's suggestion with its reason (when the app shows suggestions) and any price waiting in \
        review, how each is set (base, automatic or chosen) and about how many US dollars it is, plus the app's \
        pricing mode (keepPrices, showSuggestions or applyRecommended). Apps set to keepPrices refuse every price \
        proposal. Pass productId to read one product and territories (codes, "all", a region, "currency:EUR", \
        "suggested", "setByYou", "automatic") to read only those countries; `hint` explains the fields. Each \
        country also says how sure Atlas is of a price there and why (howSure) and the sales behind it (evidence); \
        include adds the index value, exchange rate and Apple's price grid, or "all". Read howSure before \
        propose_prices: a higher confidence is refused. Earlier changes and their results: get_price_history.
        """,
        inputSchema: MCPToolDefinition.schema(
            [
                "appId": MCPToolDefinition.string("The app's Apple ID, bundle ID, SKU or name, from list_apps."),
                "productId": MCPToolDefinition.string("A product's Apple ID, product ID or name. Leave it out for every product."),
                "include": MCPPriceInclude.property,
            ].merging(MCPCountrySelection.properties) { first, _ in first },
            required: ["appId"]
        )
    )

    func call(_ arguments: MCPToolArguments, in context: MCPToolContext) async throws -> MCPToolOutcome {
        let catalog = try await MCPPriceCatalog.load(app: arguments.string("appId"), in: context.workspace)
        let selection = try MCPCountrySelection.parse(arguments)
        let include = try MCPPriceInclude.parse(arguments)
        let products = try arguments.optionalString("productId").map { try [catalog.requireProduct($0)] } ?? catalog.catalog.products
        var entries: [JSONValue] = []
        for product in products {
            let sheet: MCPPriceSheet
            do {
                sheet = try await catalog.sheet(for: product)
            } catch {
                // One product without prices (a new subscription) doesn't hide the others.
                guard products.count > 1 else { throw error }
                entries.append([
                    "productId": .string(product.id),
                    "name": .string(product.name),
                    "sku": .string(product.productID),
                    "unavailable": .string(error.localizedDescription),
                ])
                continue
            }
            var entry = sheet.productJSON
            let countries = sheet.countryRows()
            let shown = selection.map { $0.resolve(in: countries).rows } ?? countries
            let matrix = sheet.rows()
            let rows = Dictionary(uniqueKeysWithValues: matrix.map { ($0.id, $0) })
            let dismissed = sheet.dismissedSuggestionTerritoryIDs
            let trust = MCPPriceTrustReader(sheet: sheet, include: include)
            entry["trust"] = trust.product(countries: countries, rows: matrix)
            entry["territories"] = .array(shown.compactMap { country in
                rows[country.id].map { row in
                    var territory = Self.entry(for: row, country: country, dismissed: dismissed, in: sheet).objectValue ?? [:]
                    territory.merge(trust.fields(for: row)) { first, _ in first }
                    return .object(territory)
                }
            })
            entries.append(.object(entry))
        }
        let result: JSONValue = [
            "appId": .string(catalog.app.id),
            "app": .string(catalog.app.name),
            "pricingMode": .string(catalog.mode.rawValue),
            "exchangeRates": MCPPriceTrustJSON.exchangeRates(.current),
            "hint": .string(Self.hint),
            "products": .array(entries),
        ]
        let target = products.count == 1 ? "\(catalog.app.name) · \(products[0].name)" : String(localized: "\(catalog.app.name) · prices")
        return .read(result, target: target)
    }

    /// One territory, leaving out what doesn't apply.
    private static func entry(for row: PricingRow, country: CountryPriceRow, dismissed: Set<String>, in sheet: MCPPriceSheet) -> JSONValue {
        var entry: [String: JSONValue] = [
            "territory": .string(row.territory.id),
            "name": .string(row.territory.name),
            "region": .string(row.territory.region.rawValue),
            "currency": .string(row.territory.currencyCode),
            "price": MCPPriceValue.json(row.current.customerPrice),
            "proceeds": MCPPriceValue.json(row.current.proceeds.rounded(scale: 2)),
            "setBy": .string(country.source.rawValue),
        ]
        if let usd = country.dollars(row.current.customerPrice) { entry["usd"] = MCPPriceValue.json(usd.rounded(scale: 2)) }
        if !country.isBase, PricingRow.differs(country.automatic.customerPrice, row.current.customerPrice) {
            entry["automaticPrice"] = MCPPriceValue.json(country.automatic.customerPrice)
        }
        // Nothing is suggested where a price already waits for a later day.
        if country.scheduled == nil, let recommendation = row.recommendation,
           PricingRow.differs(recommendation.price.customerPrice, row.current.customerPrice)
        {
            entry["suggested"] = MCPPriceValue.json(recommendation.price.customerPrice)
            entry["reason"] = .string(recommendation.reason)
            if dismissed.contains(row.id) { entry["dismissed"] = true }
        }
        if let queued = country.queued {
            entry["queued"] = MCPPriceValue.json(queued.price)
            entry["queuedBy"] = .string(queued.source.title)
            if queued.isAutomatic { entry["queuedAutomatic"] = true }
            if queued.cancelsScheduled { entry["cancelsScheduled"] = true }
        }
        entry.merge(besideTodaysPrice(country)) { $1 }
        if row.queued != nil || country.queued != nil {
            let alternative = sheet.product.isInAppPurchase ? nil : sheet.queuedChange(for: row.territory)?.alternative
            if let alternative, let price = CurrencyFormat.forCurrency(row.territory.currencyCode).parse(alternative.newValue) {
                entry["alternative"] = ["price": MCPPriceValue.json(price), "by": .string(alternative.source.title)]
            }
        }
        return .object(entry)
    }

    /// What App Store Connect has there beside today's price.
    private static func besideTodaysPrice(_ country: CountryPriceRow) -> [String: JSONValue] {
        var entry: [String: JSONValue] = [:]
        if let scheduled = country.scheduled {
            entry["scheduled"] = ["price": MCPPriceValue.json(scheduled.customerPrice), "startDate": .string(scheduled.resource.startDay)]
        }
        if let monthly = country.monthlyPlan { entry["monthlyPlan"] = MCPPriceValue.json(monthly.customerPrice) }
        if let groups = country.groupPrices {
            let steps = groups.nextDay == nil ? groups.steps ?? [] : []
            entry["groupPrices"] = .array(steps.map { ["fromSeats": .int($0.fromSeats), "price": MCPPriceValue.json($0.price)] })
        }
        return entry
    }
}
