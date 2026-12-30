//
//  MainWindowBackground+PriceTests.swift
//  Atlas
//

import Foundation

// Price tests that started since the last pass: their old prices go to
// Review & Push, for the push that ends them on day 28.
extension MainWindowBackground {
    func offerPriceTestReturns(store: PriceTestStore = .shared, now: Date = .now) {
        guard let queue = watchSources.changes else { return }
        let offer = PriceTestReturnOffer(queue: queue, store: store)
        for app in library.apps {
            for test in offer.run(appID: app.id, at: now) {
                navigator.toast = WorkspaceToast(message: ToastMessage(
                    text: String(localized: "The old prices for \(test.region.title) wait in Review & Push.", comment: "kind:toast")
                ))
            }
        }
    }
}
