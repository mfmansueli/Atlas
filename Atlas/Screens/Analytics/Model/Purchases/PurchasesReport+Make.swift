//
//  PurchasesReport+Make.swift
//  Atlas
//

import Foundation

extension PurchasesReport {
    /// nil when nothing was ever sold for a one-time price, or when what
    /// the app sells couldn't be read: the report calls a subscription and
    /// a lifetime unlock both "In-app purchases", so only the product's
    /// Apple ID tells them apart.
    static func make(_ reports: ReportsArchive, period: AnalyticsPeriod, products known: SoldProducts?) -> PurchasesReport? {
        let all = reports.records(.purchases)
        let once = all.filter { isOneTime($0, known: known) }
        guard !once.isEmpty else { return nil }
        let inPeriod = once.within(period)
        let products = rows(inPeriod) { record in
            isApp(record) ? (appID, record[.content]) : (record[.contentID], known?.oneTime[record[.contentID]] ?? record[.content])
        }
        return PurchasesReport(
            period: period, products: products,
            sources: rows(inPeriod) { ($0[.source], $0[.source]) },
            isPaidApp: once.contains(where: isApp),
            unknown: known.map { known in all.within(period).filter { !isApp($0) && !known.contains($0[.contentID]) }.total(.purchases) } ?? 0
        )
    }

    /// The app's own price, or a product App Store Connect lists as a
    /// one-time purchase.
    private static func isOneTime(_ record: ReportRecord, known: SoldProducts?) -> Bool {
        isApp(record) || known?.oneTime[record[.contentID]] != nil
    }

    private static func isApp(_ record: ReportRecord) -> Bool {
        record.lower(.purchaseType) == "app purchase"
    }

    private static func rows(_ records: [ReportRecord], by key: (ReportRecord) -> (id: String, name: String)) -> [Row] {
        var byID: [String: Row] = [:]
        for record in records {
            let (id, name) = key(record)
            var row = byID[id] ?? Row(id: id, name: name, purchases: 0, proceeds: 0)
            row.purchases += record.count(.purchases)
            row.proceeds += Decimal(record.count(.proceedsCents)) / 100
            byID[id] = row
        }
        return byID.values.sorted { ($0.proceeds, $1.name) > ($1.proceeds, $0.name) }
    }
}
