//
//  AppStoreConnectClient+Send.swift
//  Atlas
//

import Foundation

extension AppStoreConnectClient {
    /// How long a write waits for Apple's answer. Making a custom product
    /// page from a version in 14 languages took over a minute on Alba, and
    /// URLSession's 60 seconds gave up while Apple went on making it.
    static let writeTimeout: TimeInterval = 300

    /// Sends one write a pending change carries (`POST`, `PATCH` or `DELETE`).
    func send(_ request: PushRequest) async throws -> AppStoreConnectResponse {
        try await perform(method: request.method.rawValue, path: request.path, body: request.body)
    }

    /// `GET`s `path` (which may include a query) and returns the raw body,
    /// e.g. for a conflict check. Always asks Apple: never an answer kept,
    /// or on its way, for a section (`AppStoreConnectReadKind.push`).
    func fetch(_ path: String) async throws -> AppStoreConnectResponse {
        try await perform(method: "GET", path: path, body: nil)
    }

    private func perform(method: String, path: String, body: Data?) async throws -> AppStoreConnectResponse {
        guard let url = URL(string: path, relativeTo: Self.baseURL)?.absoluteURL else {
            throw AppStoreConnectError.invalidResponse
        }
        var request = URLRequest(url: url)
        request.httpMethod = method
        if !request.isRead { request.timeoutInterval = Self.writeTimeout }
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let body {
            request.httpBody = body
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        let answer = try await perform(request, as: .push)
        let rateLimit = AppStoreConnectRateLimit(header: answer.response.value(forHTTPHeaderField: "X-Rate-Limit"))
        return AppStoreConnectResponse(data: answer.data, rateLimit: rateLimit)
    }
}
