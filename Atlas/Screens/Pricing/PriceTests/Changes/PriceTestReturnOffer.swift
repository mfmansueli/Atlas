//
//  PriceTestReturnOffer.swift
//  Atlas
//

import Foundation

/// Adds a price test's old prices to Review & Push once its test price has
/// started, by itself and once per test. Pricing asks when it loads and the
/// main window on each background pass, so the way back isn't lost when
/// Atlas was closed in between. Nothing is pushed.
@MainActor
struct PriceTestReturnOffer {
    let queue: ChangeQueue
    let store: PriceTestStore

    /// Tests whose old prices left Review & Push without a push: the test
    /// price stays until the person puts them back.
    func missing(appID: StoreApp.ID) -> [PriceTest] {
        store.tests(for: appID).filter { $0.state == .running && PriceTestReturnStatus(of: $0, in: queue) == .missing }
    }

    /// The app's tests that are due; returns the ones it added.
    @discardableResult
    func run(appID: StoreApp.ID, at now: Date) -> [PriceTest] {
        let due = store.tests(for: appID).filter { test in
            test.isReturnDue(at: now) && queue.change(id: PriceTestChanges.changeID(.end, testID: test.id)) == nil
        }
        due.forEach { add($0, appID: appID, at: now) }
        return due
    }

    /// Puts the test's old prices in Review & Push, also after a person
    /// discarded them.
    func add(_ test: PriceTest, appID: StoreApp.ID, at now: Date) {
        queue.upsert(PriceTestChanges.comeBack(test, appID: appID, at: now))
        store.update(appID) { book in
            guard var offered = book.test(id: test.id) else { return }
            offered.wayBack = .offered(day: now)
            book.replace(offered)
        }
    }

    /// Takes them out again, because the test ends or its prices stay. A
    /// test still running gets them back with the next pass.
    func remove(_ testID: PriceTest.ID, appID: StoreApp.ID) {
        queue.discard(id: PriceTestChanges.changeID(.comeBack, testID: testID))
        store.update(appID) { book in
            guard var test = book.test(id: testID), case .offered = test.wayBack else { return }
            test.wayBack = .waiting
            book.replace(test)
        }
    }
}
