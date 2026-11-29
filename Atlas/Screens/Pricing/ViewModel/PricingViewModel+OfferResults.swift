//
//  PricingViewModel+OfferResults.swift
//  Atlas
//

import Foundation

/// Pricing → Results (board 101): trials and offers, read once and again
/// after a push (`resultsDidChange()`).
extension PricingViewModel {
    /// Reads the app's offer and price changes, once the catalog is here.
    func loadOfferResults() async {
        guard offerResults == nil, let catalog else { return }
        let model = OfferResultsModel(app: app, services: services, queue: queue)
        offerResults = model
        await model.load(catalog: catalog, records: pushRecords(), today: today())
    }

    /// Try Again after a failed read.
    func reloadOfferResults() async {
        offerResults = nil
        await loadOfferResults()
    }

    /// Whether the newest push with something to read changed only offers,
    /// so View Results opens Pricing's Results rather than a product's.
    var showsOfferResultsForLatestPush: Bool {
        let latest = pushRecords()
            .filter { $0.appID == app.id && $0.hasResults }
            .max { $0.date < $1.date }
        guard let latest else { return false }
        return !latest.changedPrices
    }
}
