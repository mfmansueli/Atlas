//
//  AppPriceAvailabilityModel.swift
//  Atlas
//

import Foundation
import Observation

/// Pricing's App Price and Availability cards for one app, as App Store
/// Connect's Pricing and Availability page has them: the app's price (or
/// Add Pricing… when it has none) and where it's sold (or Set Up
/// Availability…). Every edit is a change in Review & Push.
@MainActor
@Observable
final class AppPriceAvailabilityModel {
    let app: StoreApp
    private(set) var price: LoadState<AppPriceState> = .idle
    private(set) var availability: LoadState<AppAvailabilityState> = .idle
    /// Every country or region App Store Connect has, for the setup sheet.
    private(set) var territories: LoadState<[AppTerritory]> = .idle
    /// Apple's price points by territory, read when the price sheet asks.
    private(set) var ladders: [String: LoadState<PricePointLadder>] = [:]

    var isPriceSheetPresented = false
    var isAvailabilitySheetPresented = false

    /// Today, for pre-order and price dates; DEBUG scenes and tests pin it.
    var today: () -> Date = { .now }
    /// Opens Review & Push.
    var onOpenReview: () -> Void = {}

    @ObservationIgnored let services: any AppPriceAvailabilityServices
    @ObservationIgnored let queue: ChangeQueue

    init(app: StoreApp, services: any AppPriceAvailabilityServices, queue: ChangeQueue) {
        self.app = app
        self.services = services
        self.queue = queue
    }

    // MARK: - Reading

    /// The price and the availability; what's shown stays while they're
    /// read again.
    func load() async {
        await loadPrice()
        await loadAvailability()
    }

    func loadPrice() async {
        if price.value == nil { price = .loading }
        do {
            price = try await .loaded(services.appPrice(for: app))
        } catch {
            price = .failed(AppleErrorCopy(String(localized: "The price didn’t load.", comment: "kind:error"), error: error).text)
        }
    }

    func loadAvailability() async {
        if availability.value == nil { availability = .loading }
        do {
            availability = try await .loaded(services.availability(for: app))
        } catch {
            availability = .failed(AppleErrorCopy(String(localized: "Availability didn’t load.", comment: "kind:error"), error: error).text)
        }
    }

    /// Apple's territories, once.
    func loadTerritories() async {
        guard territories.value == nil, !territories.isLoading else { return }
        territories = .loading
        do {
            territories = try await .loaded(services.territories())
        } catch {
            territories = .failed(AppleErrorCopy(String(localized: "Countries and regions didn’t load.", comment: "kind:error"), error: error).text)
        }
    }

    func ladder(for territoryID: String) -> LoadState<PricePointLadder> {
        ladders[territoryID] ?? .idle
    }

    /// A territory's price points, once (again after a failure).
    func loadLadder(for territoryID: String) async {
        switch ladder(for: territoryID) {
        case .loaded, .loading: return
        case .idle, .failed: break
        }
        ladders[territoryID] = .loading
        do {
            ladders[territoryID] = try await .loaded(services.pricePoints(for: app, territoryID: territoryID))
        } catch {
            ladders[territoryID] = .failed(AppleErrorCopy(String(localized: "Price points didn’t load.", comment: "kind:error"), error: error).text)
        }
    }

    // MARK: - What's queued

    var queuedPrice: PendingChange? {
        AppPriceChangeBuilder.queued(in: queue, appID: app.id)
    }

    var queuedSetup: PendingChange? {
        AppAvailabilityChangeBuilder.queuedSetup(in: queue, appID: app.id)
    }

    /// The setup the queued change sends, for the card's counts.
    var queuedSetupValue: AppAvailabilitySetup? {
        queuedSetup?.requests.first.flatMap(AppPriceAvailabilityRequests.availabilitySetup(in:))
    }

    /// Whether the app is sold in a territory once the queue is pushed.
    func isAvailable(_ territory: AppTerritoryAvailability) -> Bool {
        AppAvailabilityChangeBuilder.queuedTerritoryWrites(in: queue, appID: app.id)[territory.id] ?? territory.isAvailable
    }

    /// Countries and regions turned on or off in Review & Push.
    var queuedTerritoryCount: Int {
        guard let availability = availability.value?.availability else { return 0 }
        let writes = AppAvailabilityChangeBuilder.queuedTerritoryWrites(in: queue, appID: app.id)
        return availability.territories.count { territory in writes[territory.id].map { $0 != territory.isAvailable } ?? false }
    }

    /// Where the app is sold once the queue is pushed.
    var shownAvailableCount: Int {
        guard let availability = availability.value?.availability else { return 0 }
        return availability.territories.count(where: isAvailable)
    }

    /// The base territory the price sheet starts in: today's, else the
    /// United States.
    var defaultBaseTerritory: AppTerritory {
        if let current = price.value?.current { return AppTerritory(id: current.baseTerritoryID, currencyCode: current.currencyCode) }
        return .unitedStates
    }

    // MARK: - Changes

    /// The price sheet's Add to Review & Push: a new price from `startDay`
    /// on, or as soon as Apple allows.
    func queuePrice(_ point: PricePoint, in territory: AppTerritory, from startDay: String? = nil) {
        let state = price.value ?? .notSet
        let day = canSchedulePrice(in: territory.id) ? startDay : nil
        queue.upsert(AppPriceChangeBuilder(app: app).change(point: point, in: territory, from: day, replacing: state, at: today()))
        isPriceSheetPresented = false
    }

    /// The card's Cancel beside a scheduled price: today's price stays.
    func cancelScheduledPrice(in territoryID: String) {
        guard let current = price.value?.current,
              let change = AppPriceChangeBuilder(app: app).keepingToday(in: territoryID, of: current, at: today())
        else { return }
        queue.upsert(change)
    }

    /// Whether the new price can start on a later day.
    func canSchedulePrice(in territoryID: String) -> Bool {
        AppPriceChangeBuilder.canSchedule(in: territoryID, replacing: price.value ?? .notSet)
    }

    /// What's scheduled in the base and a new price from that day replaces.
    func replacedPriceText(in territoryID: String, from startDay: String?) -> String? {
        guard let current = price.value?.current, current.baseTerritoryID == territoryID else { return nil }
        return AppPriceChangeBuilder.replaced(current, from: startDay)
    }

    /// The base country or region has this price already and nothing else
    /// is scheduled there.
    func isTodaysPrice(_ point: PricePoint, in territoryID: String) -> Bool {
        guard let current = price.value?.current, current.baseTerritoryID == territoryID else { return false }
        return current.point?.appStoreConnectID == point.appStoreConnectID && current.scheduledText(in: territoryID) == nil
    }

    func discardQueuedPrice() {
        queue.discard(id: AppPriceChangeBuilder.changeID(appID: app.id))
    }

    /// Problems Set Up Availability… shows before it queues anything.
    func problems(for setup: AppAvailabilitySetup) -> [AppAvailabilityProblem] {
        AppAvailabilityRules.problems(for: setup, today: today())
    }

    /// Set Up Availability…'s Add to Review & Push.
    func queueSetup(_ setup: AppAvailabilitySetup) {
        let change = AppAvailabilityChangeBuilder(app: app).setupChange(setup, problems: problems(for: setup))
        queue.upsert(change)
        isAvailabilitySheetPresented = false
    }

    func discardQueuedSetup() {
        queue.discard(id: AppAvailabilityChangeBuilder.setupChangeID(appID: app.id))
    }

    /// The availability sheet's Add to Review & Push: a change for every
    /// country or region that differs from App Store Connect, and none
    /// (the queued one discarded) for one put back as it is.
    func queueTerritories(_ wanted: [String: Bool]) {
        guard let availability = availability.value?.availability else { return }
        let builder = AppAvailabilityChangeBuilder(app: app)
        var changes: [PendingChange] = []
        var unchanged: [PendingChange.ID] = []
        for territory in availability.territories {
            guard let isOn = wanted[territory.territoryID] else { continue }
            if let change = builder.territoryChange(territory, available: isOn) {
                changes.append(change)
            } else {
                unchanged.append(AppAvailabilityChangeBuilder.territoryChangeID(appID: app.id, territoryID: territory.territoryID))
            }
        }
        queue.discard(ids: unchanged.filter { queue.change(id: $0) != nil })
        if !changes.isEmpty { queue.upsert(contentsOf: changes) }
        isAvailabilitySheetPresented = false
    }
}
