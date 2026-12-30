//
//  WaysToPayDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Ways to Pay's DEBUG scenes (board 112), named as on the board, on Lumen
/// Plus Annual unless they say otherwise. `DebugSceneView` asks here for ids
/// it doesn't know.
///
/// - `wp-off`: both ways off. `wp-loading`: still being read.
/// - `wp-month`: setting up paying monthly; `wp-month-low`: a price under
///   Apple's range; `wp-ctry`: where to offer it, `wp-ctry-some`: from a
///   list.
/// - `wp-acc`, `wp-qacc`, `wp-both`: one of the two, or both, just added to
///   Review & Push.
/// - `wp-qty`: setting up group prices; `wp-qty-bad`: a step that isn't
///   cheaper.
/// - `wp-on`: both on the App Store. `wp-medit`: changing the monthly price;
///   `wp-stop`: Stop Offering…'s question; `wp-stopped`: after it.
/// - `wp-qdate`: new group prices for January 15; `wp-pend`: waiting in
///   Review & Push; `wp-sched`: App Store Connect has them; `wp-cancel`:
///   Cancel the Change…'s question.
/// - `wp-sug`: the assistant's idea; `wp-qsug`: the one for groups;
///   `wp-sug-card`: the product cards with it.
/// - `wp-1m`, `wp-1mq`: Lumen Plus Monthly, off and setting up group prices.
/// - `wp-family`: Family Sharing on. `wp-unread`: the two couldn't be read;
///   `wp-failed`: nothing could.
/// - `wp-rp`: Review & Push with the three changes.
/// - `wp-prices`: Prices by Country while a change waits, on Germany.
enum WaysToPayDebugScenes {
    static let ids = [
        "wp-off", "wp-loading", "wp-month", "wp-month-low", "wp-ctry", "wp-ctry-some", "wp-acc", "wp-qacc", "wp-both", "wp-qty", "wp-qty-bad",
        "wp-on", "wp-medit",
        "wp-stop", "wp-stopped", "wp-qdate", "wp-pend", "wp-sched", "wp-cancel", "wp-sug", "wp-qsug", "wp-sug-card", "wp-1m", "wp-1mq", "wp-family",
        "wp-unread", "wp-failed", "wp-rp", "wp-prices",
    ]

    /// Two weeks before the new prices' day.
    private static let today = PricingSampleData.date("2026-12-20")
    private static let newPrices = ["34.99", "29.99", "24.99"].map(DebugWaysToPay.decimal)

    @MainActor
    static func view(for id: String) -> AnyView? {
        guard ids.contains(id) else { return nil }
        if id == "wp-rp" { return review }
        guard let launch = settingUp(id) ?? live(id) ?? other(id) else { return nil }
        let isMonthly = id.hasPrefix("wp-1m")
        return scene(launch, productID: isMonthly ? SamplePricingCatalog.lumenMonthlyID : SamplePricingCatalog.lumenAnnualID, id: id)
    }

    private static func settingUp(_ id: String) -> WaysToPayDebugLaunch? {
        switch id {
        case "wp-off", "wp-1m": WaysToPayDebugLaunch()
        case "wp-month": WaysToPayDebugLaunch(actions: [.edit(.monthly)])
        case "wp-month-low": WaysToPayDebugLaunch(actions: [.edit(.monthly), .monthlyPrice(DebugWaysToPay.decimal("2.99"))])
        case "wp-ctry": WaysToPayDebugLaunch(actions: [.edit(.monthly), .chooseCountries])
        case "wp-ctry-some": WaysToPayDebugLaunch(actions: [.edit(.monthly), .countries(["DEU", "GBR", "JPN"]), .chooseCountries])
        case "wp-acc": WaysToPayDebugLaunch(actions: [.edit(.monthly), .add(.monthly)])
        case "wp-qacc", "wp-prices": WaysToPayDebugLaunch(actions: [.edit(.groups), .add(.groups)])
        case "wp-both": WaysToPayDebugLaunch(actions: [.edit(.monthly), .add(.monthly), .edit(.groups), .add(.groups)])
        case "wp-qty", "wp-1mq": WaysToPayDebugLaunch(actions: [.edit(.groups)])
        case "wp-qty-bad": WaysToPayDebugLaunch(actions: [.edit(.groups), .groupPrices([DebugWaysToPay.decimal("41.99")], startDay: nil)])
        default: nil
        }
    }

    private static func live(_ id: String) -> WaysToPayDebugLaunch? {
        switch id {
        case "wp-on": WaysToPayDebugLaunch(state: .live)
        case "wp-medit": WaysToPayDebugLaunch(state: .live, actions: [.edit(.monthly)])
        case "wp-stop": WaysToPayDebugLaunch(state: .live, actions: [.edit(.monthly), .confirm(.stopMonthly)])
        case "wp-stopped": WaysToPayDebugLaunch(state: .live, actions: [.confirmed(.stopMonthly)])
        case "wp-qdate": WaysToPayDebugLaunch(state: .live, actions: [.edit(.groups), .groupPrices(newPrices, startDay: DebugWaysToPay.newPricesDay)])
        case "wp-pend":
            WaysToPayDebugLaunch(state: .live, actions: [.edit(.groups), .groupPrices(newPrices, startDay: DebugWaysToPay.newPricesDay), .add(.groups)])
        case "wp-sched": WaysToPayDebugLaunch(state: .scheduled)
        case "wp-cancel": WaysToPayDebugLaunch(state: .scheduled, actions: [.confirm(.cancelGroups)])
        default: nil
        }
    }

    private static func other(_ id: String) -> WaysToPayDebugLaunch? {
        switch id {
        case "wp-loading": WaysToPayDebugLaunch(state: .loading)
        case "wp-sug", "wp-sug-card": WaysToPayDebugLaunch(actions: [.suggest(.monthly)])
        case "wp-qsug": WaysToPayDebugLaunch(actions: [.suggest(.groups)])
        case "wp-family": WaysToPayDebugLaunch(state: .familySharing)
        case "wp-unread": WaysToPayDebugLaunch(state: .unread)
        case "wp-failed": WaysToPayDebugLaunch(state: .failed)
        default: nil
        }
    }

    @MainActor
    private static func scene(_ ways: WaysToPayDebugLaunch, productID: String, id: String) -> AnyView {
        var workspace = WorkspaceServices.debug
        var pricing = SamplePricingServices()
        let tab = id == "wp-prices" ? PricingProductTab.pricesByCountry : .waysToPay
        pricing.launch = PricingDebugLaunch(
            showsProducts: true, productPage: PricingProductRoute(productID: productID, tab: tab), today: today,
            countries: id == "wp-prices" ? PricesByCountryDebugLaunch(popoverTerritory: "DEU") : nil, waysToPay: ways,
            closesProductPage: id == "wp-sug-card"
        )
        workspace.pricing = pricing
        return AnyView(DebugMainScene(
            services: workspace, selectedAppID: DebugFixtures.AppID.lumen, section: .subscriptionPricing, pendingChanges: [],
            pushRecords: DebugWorkspace.pushRecords, pricingModes: DebugWorkspace.pricingModes
        ))
    }

    // MARK: - Review & Push

    /// Paying monthly and new group prices for January 15 on Annual, and
    /// Monthly's first group prices.
    @MainActor
    private static var review: AnyView {
        AnyView(DebugMainScene(
            services: .debug, selectedAppID: DebugFixtures.AppID.lumen, section: .subscriptionPricing, pendingChanges: queued, presentedSheet: .review
        ))
    }

    @MainActor private static let queued: [PendingChange] = {
        let catalog = SamplePricingCatalog.catalog(for: DebugFixtures.AppID.lumen)
        guard let annual = catalog.product(id: SamplePricingCatalog.lumenAnnualID), let monthly = catalog.product(id: SamplePricingCatalog.lumenMonthlyID)
        else { return [] }
        let off = DebugWaysToPay.ways(for: annual, state: .off)
        let sold = DebugWaysToPay.ways(for: annual, state: .live)
        let next = DebugWaysToPay.ways(for: annual, state: .scheduled).scheduled.mapValues(\.steps)
        let first = DebugWaysToPay.ways(for: monthly, state: .live).prices.mapValues(\.steps)
        let points = (sold.monthly.value?.prices ?? [:]).mapValues { WaysToPayPoint(price: $0.price, pricePointID: $0.pricePointID) }
        let appID = DebugFixtures.AppID.lumen
        return [
            WaysToPayChangeFactory(appID: appID, product: annual, ways: off).monthly(MonthlyPlanDraft(territoryID: "DEU", prices: points)),
            WaysToPayChangeFactory(appID: appID, product: annual, ways: sold)
                .groups(GroupPricesDraft(territoryID: "USA", countries: next, startDay: DebugWaysToPay.newPricesDay)),
            WaysToPayChangeFactory(appID: appID, product: monthly, ways: DebugWaysToPay.ways(for: monthly, state: .off))
                .groups(GroupPricesDraft(territoryID: "USA", countries: first)),
        ].compactMap(\.self)
    }()
}
#endif
