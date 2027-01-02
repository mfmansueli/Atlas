//
//  ProductPriceSheet+SampleSchedule.swift
//  Atlas
//

import Foundation

extension ProductPriceSheet {
    /// The sheet as App Store Connect would read it with this schedule:
    /// prices set by hand, Apple's automatic price everywhere else, and
    /// what starts later.
    func with(_ schedule: ManualPriceSchedule) -> ProductPriceSheet {
        var sheet = self
        sheet.manualPrices = schedule.prices
        sheet.manualTerritoryIDs = schedule.currentTerritoryIDs
        for (territoryID, price) in prices {
            let points = ladders[territoryID]?.points ?? []
            let point = { (manual: ManualPrice?) in
                manual.flatMap { manual in points.first { $0.appStoreConnectID == manual.pricePointID } }
            }
            let current = schedule.current(in: territoryID)
            sheet.prices[territoryID]?.current = current == nil ? price.equalized : point(current) ?? price.current
            let later = schedule.later(in: territoryID).first
            sheet.scheduled[territoryID] = point(later).flatMap { point in
                later?.startDay.map { ScheduledPrice(startDay: $0, point: point) }
            }
        }
        if let base = sheet.prices[baseTerritoryID]?.current.customerPrice { sheet.basePrice = base }
        return sheet
    }
}
