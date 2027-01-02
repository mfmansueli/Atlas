//
//  AppPriceDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Pricing's App Price and Availability DEBUG scenes
/// (`-AtlasDebugScene <id>`):
///
/// - `app-price-none`: Quiet Timer, with no price, no availability and no
///   subscriptions, as a new app is in App Store Connect.
/// - `app-price-add`, `app-availability-setup`: the same with Add Pricing…
///   or Set Up Availability… open.
/// - `app-price-queued`: Quiet Timer's $2.99 price and availability
///   everywhere, waiting in Review & Push.
/// - `app-price-set`: Tempo Metronome at $2.99, sold everywhere but China
///   mainland, on the Prices page's cards.
/// - `app-price-change`, `app-availability-edit`: Tempo's Change Price… or
///   Edit Countries and Regions… open.
/// - `app-price-scheduled`: Tempo at $2.99, with $3.99 set for 30 days
///   from today and Brazil's price set by hand.
/// - `app-price-dated`: Tempo's $3.99 on a later day, waiting in Review &
///   Push; with `-sheet`, its Change Price… open.
/// - `app-price-error`: both cards after a failed read.
enum AppPriceDebugScenes {
    typealias AppIDs = DebugFixtures.AppID

    static let ids = [
        "app-price-none", "app-price-add", "app-availability-setup", "app-price-queued",
        "app-price-set", "app-price-change", "app-availability-edit", "app-price-error",
        "app-price-scheduled", "app-price-dated", "app-price-dated-sheet",
    ]

    @MainActor
    static func view(for id: String) -> AnyView? {
        switch id {
        case "app-price-none": newApp()
        case "app-price-add": newApp(opens: .price)
        case "app-availability-setup": newApp(opens: .availability)
        case "app-price-queued": newApp(pendingChanges: queuedChanges())
        case "app-price-set": pricedApp()
        case "app-price-change": pricedApp(opens: .price)
        case "app-availability-edit": pricedApp(opens: .availability)
        case "app-price-error": pricedApp(services: SampleAppPriceAvailabilityServices(error: .server(statusCode: 500, detail: nil)))
        case "app-price-scheduled": pricedApp(services: SampleAppPriceAvailabilityServices(schedules: [AppIDs.tempo: scheduledPrices()]))
        case "app-price-dated": pricedApp(pendingChanges: datedChange())
        case "app-price-dated-sheet": pricedApp(opens: .price, pendingChanges: datedChange())
        default: nil
        }
    }

    /// Quiet Timer: nothing set up.
    @MainActor
    private static func newApp(opens: AppPriceDebugSheet? = nil, pendingChanges: [PendingChange] = DebugWorkspace.pendingChanges) -> AnyView {
        var services = WorkspaceServices.debug
        services.appPriceAvailability = SampleAppPriceAvailabilityServices(opens: opens)
        return AnyView(DebugMainScene(
            services: services,
            selectedAppID: AppIDs.quiet,
            section: .subscriptionPricing,
            pendingChanges: pendingChanges,
            pricingModes: DebugWorkspace.pricingModes.merging([AppIDs.quiet: .showSuggestions]) { $1 }
        ))
    }

    /// Tempo Metronome on the Prices page's cards.
    @MainActor
    private static func pricedApp(
        opens: AppPriceDebugSheet? = nil, services appServices: SampleAppPriceAvailabilityServices? = nil,
        pendingChanges: [PendingChange] = DebugWorkspace.pendingChanges
    ) -> AnyView {
        var services = WorkspaceServices.debug
        var appPrice = appServices ?? SampleAppPriceAvailabilityServices()
        appPrice.opens = opens
        services.appPriceAvailability = appPrice
        services.pricing = SamplePricingServices(launch: PricingDebugLaunch(showsProducts: true))
        return AnyView(DebugMainScene(
            services: services, selectedAppID: AppIDs.tempo, section: .subscriptionPricing, pendingChanges: pendingChanges
        ))
    }

    /// 30 days from today.
    private static var laterDay: String { AnalyticsDay(.now).adding(30).iso }

    @MainActor
    private static func point(_ price: String, in territoryID: String) -> PricePoint? {
        SampleAppPriceAvailabilityServices.ladder(territoryID: territoryID).points.first { $0.customerPrice == Decimal(string: price) }
    }

    /// $2.99, then $3.99; Brazil's set by hand.
    @MainActor
    private static func scheduledPrices() -> ManualPriceSchedule {
        var schedule = ManualPriceSchedule(baseTerritoryID: "USA", prices: [], today: AnalyticsDay(.now).iso)
        schedule.set(point("2.99", in: "USA")?.appStoreConnectID ?? "", in: "USA")
        schedule.set(point("14.99", in: "BRA")?.appStoreConnectID ?? "", in: "BRA")
        schedule.set(point("3.99", in: "USA")?.appStoreConnectID ?? "", in: "USA", from: laterDay)
        return schedule
    }

    /// Tempo's $3.99 on a later day, queued by hand.
    @MainActor
    private static func datedChange() -> [PendingChange] {
        guard let app = DebugFixtures.apps.first(where: { $0.id == AppIDs.tempo }), let today = point("2.99", in: "USA"), let next = point("3.99", in: "USA")
        else { return DebugWorkspace.pendingChanges }
        let current = AppCurrentPrice(scheduleID: "debug-schedule-\(app.id)", baseTerritoryID: "USA", currencyCode: "USD", point: today)
        let change = AppPriceChangeBuilder(app: app).change(point: next, in: .unitedStates, from: laterDay, replacing: .set(current))
        return DebugWorkspace.pendingChanges + [change]
    }

    /// Quiet Timer's $2.99 and availability everywhere, queued by hand.
    @MainActor
    private static func queuedChanges() -> [PendingChange] {
        guard let app = DebugFixtures.apps.first(where: { $0.id == AppIDs.quiet }) else { return DebugWorkspace.pendingChanges }
        let ladder = SampleAppPriceAvailabilityServices.ladder(territoryID: "USA")
        let point = ladder.points.first { $0.customerPrice == Decimal(string: "2.99") } ?? ladder.points[0]
        let price = AppPriceChangeBuilder(app: app).change(point: point, in: .unitedStates, replacing: .notSet)
        let ids = TerritoryCatalog.standard.territories.map(\.id)
        let setup = AppAvailabilityChangeBuilder(app: app).setupChange(.everywhere(ids))
        return DebugWorkspace.pendingChanges + [price, setup]
    }
}
#endif
