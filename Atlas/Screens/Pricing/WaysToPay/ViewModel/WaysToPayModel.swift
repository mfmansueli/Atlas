//
//  WaysToPayModel.swift
//  Atlas
//

import Foundation
import Observation

/// Ways to Pay's state: what each subscription has, read once when its tab
/// shows, and what's being set up on the open one.
@MainActor
@Observable
final class WaysToPayModel {
    private(set) var states: [PricingProduct.ID: LoadState<WaysToPay>] = [:]
    private var failures: [PricingProduct.ID: AppleErrorCopy] = [:]
    /// Counts what was forgotten, so the tab on screen reads again.
    private(set) var generation = 0
    /// The cards being edited; they belong to one product.
    var monthlyEditor: MonthlyPlanEditor?
    var groupsEditor: GroupPricesEditor?
    var confirmation: WaysToPayConfirmation?
    var isChoosingCountries = false
    /// Why the last Add didn't go to Review & Push, under its card.
    var stops: [WayToPay: String] = [:]
    /// Suggestions being worked out after Accept.
    var accepting: Set<WaysToPaySuggestion.ID> = []
    /// Reads in place of the transport's (DEBUG scenes and tests).
    @ObservationIgnored var reader: (any WaysToPayReading)?
    /// The app's own; tests give another one.
    @ObservationIgnored var suggestions: WaysToPaySuggestionStore

    init(suggestions: WaysToPaySuggestionStore? = nil) {
        self.suggestions = suggestions ?? .shared
    }

    func state(for productID: PricingProduct.ID) -> LoadState<WaysToPay> {
        states[productID] ?? .idle
    }

    /// Why the last read failed, with Apple's own words for Details.
    func failure(of productID: PricingProduct.ID) -> AppleErrorCopy? {
        failures[productID]
    }

    func reading(_ transport: () -> (any PushTransport)?) -> (any WaysToPayReading)? {
        reader ?? transport().map { WaysToPayReader(transport: $0) }
    }

    /// Reads what's on unless it's read or being read.
    func load(_ product: PricingProduct, transport: () -> (any PushTransport)?) async {
        switch state(for: product.id) {
        case .loading, .loaded: return
        case .idle, .failed: break
        }
        let what = String(localized: "Ways to pay didn’t load.", comment: "kind:error")
        guard let reader = reading(transport) else {
            fail(product.id, AppleErrorCopy(summary: what, details: nil))
            return
        }
        states[product.id] = .loading
        failures[product.id] = nil
        do {
            states[product.id] = try await .loaded(reader.ways(for: product))
        } catch {
            fail(product.id, AppleErrorCopy(what, error: error))
        }
    }

    /// After Refresh or a push: read again when shown.
    func forget() {
        states = [:]
        failures = [:]
        generation += 1
        closeEditors()
    }

    /// Another product's page, or nothing left to edit.
    func closeEditors() {
        monthlyEditor = nil
        groupsEditor = nil
        confirmation = nil
        isChoosingCountries = false
        stops = [:]
    }

    /// Editors of another product close when this one's tab shows.
    func open(_ productID: PricingProduct.ID) {
        let editing = monthlyEditor?.product.id ?? groupsEditor?.product.id
        if let editing, editing != productID { closeEditors() }
        if editing == nil { stops = [:] }
    }

    func isEditing(_ way: WayToPay) -> Bool {
        switch way {
        case .monthly: monthlyEditor != nil
        case .groups: groupsEditor != nil
        }
    }

    func close(_ way: WayToPay) {
        switch way {
        case .monthly:
            monthlyEditor = nil
            isChoosingCountries = false
        case .groups: groupsEditor = nil
        }
        stops[way] = nil
    }

    private func fail(_ productID: PricingProduct.ID, _ copy: AppleErrorCopy) {
        states[productID] = .failed(copy.summary)
        failures[productID] = copy
    }
}
