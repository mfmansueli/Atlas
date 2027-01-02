//
//  LiveAppleAdsService.swift
//  Atlas
//

import Foundation

/// Reads the Apple Ads Platform API. The session keeps nothing on disk, and
/// nothing here is logged: a request has the token or the signed secret.
struct LiveAppleAdsService: AppleAdsService {
    /// Sends one request; canned answers in tests.
    var send: @Sendable (URLRequest) async throws -> (Data, HTTPURLResponse) = { request in
        let (data, response) = try await Self.session.data(for: request)
        guard let response = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        return (data, response)
    }

    var now: @Sendable () -> Date = { Date() }
    private let tokens = AppleAdsTokens()

    private static let session = URLSession(configuration: .ephemeral)

    init(
        send: (@Sendable (URLRequest) async throws -> (Data, HTTPURLResponse))? = nil, now: (@Sendable () -> Date)? = nil
    ) {
        if let send { self.send = send }
        if let now { self.now = now }
    }

    func accounts(for credentials: AppleAdsCredentials) async throws(AppleAdsError) -> [AppleAdsAccount] {
        let data = try await answer(for: credentials) { token in AppleAdsRequest.accounts(token: token) }
        guard let accounts = AppleAdsAnswer.accounts(in: data) else { throw .server(details: nil) }
        return accounts
    }

    func popularity(of words: [String], in country: String, for connection: AppleAdsConnection) async throws(AppleAdsError) -> AppleAdsPopularity {
        let latest = AppleAdsMonth.latest(at: now())
        let data = try await answer(for: connection.credentials) { token in
            try AppleAdsRequest.popularity(of: words, in: country, accountID: connection.account.id, token: token, latest: latest)
        }
        guard let popularity = AppleAdsAnswer.popularity(in: data, country: country) else { throw .server(details: nil) }
        return popularity
    }

    func ideas(for appID: String, in country: String, with connection: AppleAdsConnection) async throws(AppleAdsError) -> [AppleAdsIdea] {
        let data = try await answer(for: connection.credentials) { token in
            try AppleAdsRequest.ideas(for: appID, in: country, accountID: connection.account.id, token: token)
        }
        guard let ideas = AppleAdsAnswer.ideas(in: data) else { throw .server(details: nil) }
        return ideas
    }

    func phrases(for appID: String, with connection: AppleAdsConnection) async throws(AppleAdsError) -> [AppleAdsIdea] {
        let data = try await answer(for: connection.credentials) { token in
            try AppleAdsRequest.phrases(for: appID, accountID: connection.account.id, token: token)
        }
        guard let phrases = AppleAdsAnswer.phrases(in: data) else { throw .server(details: nil) }
        return phrases
    }

    /// One week at a time, so the week shown is the one that was asked for.
    /// The newest one can be late: then the week before it, once.
    func mostSearched(in genre: AppleAdsGenre, country: String, with connection: AppleAdsConnection) async throws(AppleAdsError) -> AppleAdsMostSearched {
        let latest = AppleAdsWeek.latest(at: now())
        for week in [latest, latest.previous] {
            let data = try await answer(for: connection.credentials) { token in
                try AppleAdsRequest.mostSearched(in: genre, country: country, week: week, accountID: connection.account.id, token: token)
            }
            guard let words = AppleAdsAnswer.mostSearched(in: data) else { throw .server(details: nil) }
            if !words.isEmpty { return AppleAdsMostSearched(week: week, words: words) }
        }
        return AppleAdsMostSearched(week: latest, words: [])
    }

    // MARK: - Sending

    /// The body of a request made with a token. A token Apple stopped
    /// taking early is replaced once.
    private func answer(for credentials: AppleAdsCredentials, _ request: (String) throws -> URLRequest?) async throws(AppleAdsError) -> Data {
        let (token, isKept) = try await token(for: credentials)
        do throws(AppleAdsError) {
            return try await body(of: Self.made { try request(token) })
        } catch {
            guard isKept, case .refused = error else { throw error }
            await tokens.forget()
            let (fresh, _) = try await self.token(for: credentials)
            return try await body(of: Self.made { try request(fresh) })
        }
    }

    private func token(for credentials: AppleAdsCredentials) async throws(AppleAdsError) -> (String, isKept: Bool) {
        let date = now()
        if let kept = await tokens.token(for: credentials, at: date) { return (kept, true) }
        let request = try Self.made {
            try AppleAdsRequest.token(clientID: credentials.ids.clientID, secret: AppleAdsClientSecret.token(for: credentials, issuedAt: date))
        }
        guard let token = try await AppleAdsAnswer.token(in: body(of: request, isToken: true)) else { throw .server(details: nil) }
        await tokens.keep(token, for: credentials, at: date)
        return (token.accessToken, false)
    }

    private static func made(_ request: () throws -> URLRequest?) throws(AppleAdsError) -> URLRequest {
        guard let request = try? request() else { throw .refused(details: nil) }
        return request
    }

    private func body(of request: URLRequest, isToken: Bool = false) async throws(AppleAdsError) -> Data {
        let data: Data
        let response: HTTPURLResponse
        do {
            (data, response) = try await send(request)
        } catch {
            throw .offline(details: AppleErrorCopy.details(for: error))
        }
        guard (200..<300).contains(response.statusCode) else { throw Self.error(in: data, response: response, isToken: isToken) }
        return data
    }

    /// The token request says 400 for IDs it doesn't know; the API says
    /// 401 for a token and 403 for a role.
    private static func error(in data: Data, response: HTTPURLResponse, isToken: Bool) -> AppleAdsError {
        let details = AppleAdsAnswer.errorDetails(in: data, statusCode: response.statusCode)
        return switch response.statusCode {
        case 400 where isToken, 403 where isToken, 401: .refused(details: details)
        case 403: .notAllowed(details: details)
        case 429: .tooMany(retryAfter: retryAfter(in: response))
        default: .server(details: details)
        }
    }

    /// Apple's `Retry-After`, else `RateLimit-Reset`, both in seconds.
    /// https://developer.apple.com/documentation/apple-ads-platform-api/rate-limits
    private static func retryAfter(in response: HTTPURLResponse) -> TimeInterval? {
        ["Retry-After", "RateLimit-Reset"].lazy.compactMap { response.value(forHTTPHeaderField: $0).flatMap(TimeInterval.init) }.first { $0 >= 0 }
    }
}
