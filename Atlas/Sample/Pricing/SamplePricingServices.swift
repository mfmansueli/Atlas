//
//  SamplePricingServices.swift
//  Atlas
//

import Foundation

/// `PricingServices` for the Sample App and DEBUG scenes: the sample apps' canned data, or
/// `error`. Never contacts App Store Connect.
@MainActor
struct SamplePricingServices: PricingServices {
    var error: AppStoreConnectError?
    /// Thrown by price sheets alone, e.g. `PricingSheetError.noStartingPrice`.
    var sheetError: PricingSheetError?
    /// How long a price sheet takes to arrive; long enough keeps the skeleton up.
    var sheetDelay: Duration?
    /// Answers the first sheet at once and delays only the ones after it (a refresh).
    var delaysRefreshOnly = false
    /// False plays a key whose role can't read Sales and Trends.
    var canReadSales = true
    #if DEBUG
    /// The state a scene opens in once prices have loaded.
    var launch: PricingDebugLaunch?
    #endif
    /// The index a scene prices by instead of the sample (`pr-prod-index*`
    /// use the real bundled one).
    var snapshot: PriceIndexSnapshot?
    /// Sheets arrive on simulated ladders, as App Store Connect's do until
    /// Apple's price points are read (`pr-prod-checking`).
    var simulatesGrid = false
    /// Lumen Plus Annual with a scheduled price, a monthly plan and volume
    /// prices, and Lumen Lifetime with a scheduled one (`SampleLaterPrices`,
    /// `pr-prod-later`, `pr-prod-life-later`).
    var hasLaterPrices = false
    /// How long Apple's price points take to arrive.
    var laddersDelay: Duration?
    /// Thrown by price point reads alone (`pr-prod-grid-error`).
    var laddersError: AppStoreConnectError?
    /// Lumen Plus Annual's sales in place of the sample's
    /// (`SamplePricingSales`, `pr-prod-sales*`).
    var sales: PricingSalesData?
    /// The price history Results reads; when set, its kept windows are the
    /// sales Results compare (`pr-prod-results-read`).
    var priceChanges: [PriceChangeRecord] = []
    /// When Apple's price points read for every territory, for
    /// get_prices' grid; nil keeps no read date.
    var laddersReadOn: Date?
    /// What Results' trials and offers read (board 101, `pr-trials*`); nil
    /// reads nothing.
    var offerInput: PricingSalesInput?
    /// How long that read takes; long enough keeps the skeleton up.
    var offerInputDelay: Duration?
    /// Thrown by that read alone (`pr-trials-fail`).
    var offerInputError: AppStoreConnectError?
    /// Added to the first subscription group (`pm-*`: one Apple hasn't
    /// approved, and enough to fill the promoted purchases).
    var extraProducts: [PricingProduct] = []
    /// The Sample App's pushed prices; nil in DEBUG scenes.
    var ledger: SampleLedger?
    /// The Sample App's sales: Analytics' own, with the prices pushed
    /// before, read as a real account's are. Nil in DEBUG scenes, which have
    /// the boards' numbers.
    var liveSales: LivePricingSales?
    let calls = SamplePricingCallLog()

    func summary(for app: StoreApp) async throws -> PricingSummary {
        if let error { throw error }
        return SampleSummaries.pricing(for: app.id)
    }

    func catalog(for app: StoreApp) async throws -> PricingCatalog {
        if let error { throw error }
        var catalog = SamplePricingCatalog.catalog(for: app.id)
        if !extraProducts.isEmpty, !catalog.groups.isEmpty { catalog.groups[0].products += extraProducts }
        if let ledger { catalog = ledger.applying(to: catalog) }
        liveSales?.register(catalog, appID: app.id)
        return catalog
    }

    func priceSheet(for product: PricingProduct, commission: Commission) async throws -> ProductPriceSheet {
        let request = calls.recordSheetRequest()
        if let sheetDelay, !delaysRefreshOnly || request > 1 { try await Task.sleep(for: sheetDelay) }
        if let error { throw error }
        if let sheetError { throw sheetError }
        var sheet = SamplePriceSheets.sheet(for: product, commission: commission, canReadSales: canReadSales)
        if simulatesGrid { sheet.exactLadderIDs = [] }
        if let sales, isLumenAnnual(product) { sheet.sales = sales }
        if let ledger {
            sheet = product.isInAppPurchase ? ledger.applyingSchedule(to: sheet) : ledger.applying(to: sheet, commission: commission)
        }
        liveSales?.fill(&sheet, product: product)
        guard hasLaterPrices else { return sheet }
        if product.isInAppPurchase { return SampleLaterPrices.addingToPurchase(sheet) }
        return isLumenAnnual(product) ? SampleLaterPrices.adding(to: sheet) : sheet
    }

    func ladders(for product: PricingProduct, territoryIDs: [String], commission: Commission) async throws -> [String: PricePointLadder] {
        calls.recordLadderRequest(territoryIDs)
        if let laddersDelay { try await Task.sleep(for: laddersDelay) }
        if let laddersError { throw laddersError }
        let ladders = SamplePriceSheets.sheet(for: product, commission: commission, canReadSales: canReadSales).ladders
        return ladders.filter { territoryIDs.contains($0.key) }
    }

    /// Every territory read on `laddersReadOn`, when it's set.
    func ladderReadDates(for _: String, commission _: Commission) -> [String: Date] {
        guard let laddersReadOn else { return [:] }
        return Dictionary(uniqueKeysWithValues: TerritoryCatalog.standard.territories.map { ($0.id, laddersReadOn) })
    }

    /// Notes what a push asked to drop; DEBUG services keep no ladders.
    func forgetLadders(for productID: String, fetchedBefore date: Date) async {
        calls.recordForget(productID: productID, before: date)
    }

    /// Lumen Plus Annual's offers; other products have none, but for
    /// Monthly's free week in the Sample App (`SampleOffers`).
    func offers(for product: PricingProduct) async throws -> [SubscriptionOffer] {
        if let error { throw error }
        guard SampleStage.isOpen else { return isLumenAnnual(product) ? PricingSampleData.offers : [] }
        switch product.id {
        case SamplePricingCatalog.lumenAnnualID: return SampleOffers.annual
        case SamplePricingCatalog.lumenMonthlyID: return SampleOffers.monthly
        default: return []
        }
    }

    /// Lumen Plus Annual's existing subscribers; other products have none.
    func subscribers(for product: PricingProduct) async throws -> [String: Int]? {
        if let error { throw error }
        if let liveSales { return liveSales.subscribers(for: product, baseTerritoryID: "USA") }
        return isLumenAnnual(product) ? SamplePricingResults.subscribers() : [:]
    }

    /// Lumen Plus Annual's sales around the sample push; nil for a key that
    /// can't read sales.
    func salesComparison(for product: PricingProduct, territoryIDs: [String], changedOn date: Date) async throws -> [String: SalesComparison]? {
        if let error { throw error }
        if let liveSales { return liveSales.comparison(for: product, territoryIDs: territoryIDs, changedOn: date, baseTerritoryID: "USA") }
        guard canReadSales else { return nil }
        guard isLumenAnnual(product) else { return [:] }
        if !priceChanges.isEmpty {
            var kept: [String: SalesComparison] = [:]
            for record in priceChanges where territoryIDs.contains(record.territoryID) {
                guard let before = record.before, let after = record.after else { continue }
                kept[record.territoryID] = SalesComparison(before: SalesWindow(signal: before), after: SalesWindow(signal: after))
            }
            return kept
        }
        return SamplePricingResults.salesComparison().filter { territoryIDs.contains($0.key) }
    }

    func priceHistory(for product: PricingProduct) -> [PriceChangeRecord] {
        if let liveSales { return liveSales.priceHistory(for: product) }
        return priceChanges.filter { $0.productID == product.id }.sorted { $0.date > $1.date }
    }

    /// The Sample App's downloads, trials and paid starts as Analytics has
    /// them, or the scene's (`DebugOfferResults`).
    func salesInput(for app: StoreApp) async throws -> PricingSalesInput? {
        if let offerInputDelay { try await Task.sleep(for: offerInputDelay) }
        if let error = offerInputError ?? error { throw error }
        guard let liveSales else { return offerInput }
        return PricingSalesInput(store: liveSales.analytics, appID: app.id, usesSalesData: liveSales.usesSalesData())
    }

    /// The sample snapshot, which already holds the imported custom index,
    /// unless the scene set `snapshot`.
    func indexSnapshot() -> PriceIndexSnapshot {
        snapshot ?? PricingSampleData.shared.snapshot
    }

    private func isLumenAnnual(_ product: PricingProduct) -> Bool {
        product.id == SamplePricingCatalog.lumenAnnualID
    }
}
