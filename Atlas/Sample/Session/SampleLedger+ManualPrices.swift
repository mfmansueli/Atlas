//
//  SampleLedger+ManualPrices.swift
//  Atlas
//

import Foundation

/// The price schedules pushed in the sample: the app's own and an in-app
/// purchase's, with the prices that start later. Each push holds the whole
/// schedule, so the last one is what App Store Connect would have.
extension SampleLedger {
    func appPriceSchedule(appID: StoreApp.ID, today: Date = .now) -> ManualPriceSchedule? {
        schedule(pushedAs: AppPriceChangeBuilder.changeID(appID: appID), today: today)
    }

    /// `sheet` with the in-app purchase's pushed schedule.
    func applyingSchedule(to sheet: ProductPriceSheet, today: Date = .now) -> ProductPriceSheet {
        let id = InAppPurchaseCountryPrices.changeID(productID: sheet.productID)
        guard let schedule = schedule(pushedAs: id, today: today) else { return sheet }
        return sheet.with(schedule)
    }

    private func schedule(pushedAs id: PendingChange.ID, today: Date) -> ManualPriceSchedule? {
        pushed(id).first { $0.id == id }?.requests.first.flatMap { PriceScheduleOwner.schedule(in: $0, today: AnalyticsDay(today).iso) }
    }
}
