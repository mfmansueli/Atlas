//
//  OffSaleReader.swift
//  Atlas
//

import Foundation

/// Where Apple keeps an app off sale, for the places outside App
/// Information: from its page's model once App Compliance was read this
/// launch, else from the app's summary.
@MainActor
struct OffSaleReader {
    let summaries: AppSummaryStore
    var model: @MainActor (StoreApp.ID) -> AppInformationViewModel? = { _ in nil }

    func notices(for appID: StoreApp.ID) -> [OffSaleNotice] {
        if let model = model(appID), let report = model.complianceReport {
            // Before the first release nothing is on sale yet.
            return model.content?.versions.contains { $0.state.isLive } == true ? report.offSale : []
        }
        return summaries.appInformation[appID]?.value?.offSale ?? []
    }
}
