//
//  AppStoreConnectClient+Analytics.swift
//  Atlas
//

import Foundation

/// The Analytics Reports API: ask Apple to make an app's reports, then walk
/// request → reports → instances → segments and download the files.
extension AppStoreConnectClient {
    func analyticsReportRequests(appID: String) async throws -> [AppStoreConnectResource<AnalyticsReportRequestAttributes>] {
        try await allPages(of: "/v1/apps/\(appID)/analyticsReportRequests", query: [
            URLQueryItem(name: "fields[analyticsReportRequests]", value: "accessType,stoppedDueToInactivity"),
            URLQueryItem(name: "limit", value: "200"),
        ])
    }

    /// Asks Apple to make reports for the app, and returns the request's id.
    /// Only an Admin key may; any other role gets 403.
    @discardableResult
    func createAnalyticsReportRequest(appID: String, accessType: String) async throws -> String? {
        let body: [String: Any] = ["data": [
            "type": "analyticsReportRequests",
            "attributes": ["accessType": accessType],
            "relationships": ["app": ["data": ["type": "apps", "id": appID]]],
        ]]
        let data = try JSONSerialization.data(withJSONObject: body)
        let response = try await send(PushRequest(method: .post, path: "/v1/analyticsReportRequests", body: data))
        // Made, whatever the answer looks like: an id that can't be read
        // isn't a failure.
        let answer = try? JSONSerialization.jsonObject(with: response.data) as? [String: Any]
        return (answer?["data"] as? [String: Any])?["id"] as? String
    }

    func deleteAnalyticsReportRequest(id: String) async throws {
        _ = try await send(PushRequest(method: .delete, path: "/v1/analyticsReportRequests/\(id)", body: nil))
    }

    /// The request's reports, of one category, or every one when it's nil
    /// (the newer reports are matched by name, whatever Apple files them
    /// under).
    func analyticsReports(requestID: String, category: String?) async throws -> [AppStoreConnectResource<AnalyticsReportAttributes>] {
        var query = [URLQueryItem(name: "limit", value: "200")]
        if let category { query.insert(URLQueryItem(name: "filter[category]", value: category), at: 0) }
        return try await allPages(of: "/v1/analyticsReportRequests/\(requestID)/reports", query: query)
    }

    func analyticsReportInstances(
        reportID: String, granularity: String = "DAILY"
    ) async throws -> [AppStoreConnectResource<AnalyticsReportInstanceAttributes>] {
        try await allPages(of: "/v1/analyticsReports/\(reportID)/instances", query: [
            URLQueryItem(name: "filter[granularity]", value: granularity),
            URLQueryItem(name: "limit", value: "200"),
        ])
    }

    func analyticsReportSegments(instanceID: String) async throws -> [AppStoreConnectResource<AnalyticsReportSegmentAttributes>] {
        try await allPages(of: "/v1/analyticsReportInstances/\(instanceID)/segments", query: [URLQueryItem(name: "limit", value: "200")])
    }

    /// One segment's file. The URL is signed already, so it goes without
    /// the API key.
    func downloadAnalyticsSegment(_ url: URL) async throws -> Data {
        try await readRetry.run {
            let (data, response) = try await transport.send(URLRequest(url: url))
            guard let http = response as? HTTPURLResponse else { throw AppStoreConnectError.invalidResponse }
            guard (200..<300).contains(http.statusCode) else { throw AppStoreConnectError(statusCode: http.statusCode, body: data) }
            return data
        }
    }
}
