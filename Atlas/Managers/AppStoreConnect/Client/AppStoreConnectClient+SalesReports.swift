//
//  AppStoreConnectClient+SalesReports.swift
//  Atlas
//

import Foundation

/// Sales and Trends: one day's report for the whole vendor, as the gzip
/// file Apple sends.
extension AppStoreConnectClient {
    /// nil when Apple has no report for that day (404: nothing sold, or not
    /// made yet).
    func salesReport(vendorNumber: String, type: String, subType: String, version: String, date: String) async throws -> Data? {
        var request = URLRequest(url: url("/v1/salesReports", query: [
            URLQueryItem(name: "filter[frequency]", value: "DAILY"),
            URLQueryItem(name: "filter[reportType]", value: type),
            URLQueryItem(name: "filter[reportSubType]", value: subType),
            URLQueryItem(name: "filter[vendorNumber]", value: vendorNumber),
            URLQueryItem(name: "filter[version]", value: version),
            URLQueryItem(name: "filter[reportDate]", value: date),
        ]))
        request.setValue("application/a-gzip", forHTTPHeaderField: "Accept")
        do {
            return try await perform(request, as: .section).data
        } catch AppStoreConnectError.notFound {
            return nil
        }
    }
}
