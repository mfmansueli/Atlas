//
//  AppStoreConnectClient.swift
//  Atlas
//

import Foundation

/// Talks to the App Store Connect API with an API key. Endpoints live
/// in extensions per resource (`AppStoreConnectClient+Apps`, …); this type
/// only builds URLs, reads JSON and follows pagination; `+Perform` signs the
/// requests and maps HTTP errors.
struct AppStoreConnectClient: Sendable {
    static let baseURL = URL(string: "https://api.appstoreconnect.apple.com")!

    let credentials: AppStoreConnectCredentials
    var transport: any HTTPTransport = URLSession.shared
    var now: @Sendable () -> Date = { Date() }
    /// Where every read notes the hourly quota left.
    var quota: AppStoreConnectQuota = .shared
    /// Where an own key's refusals are noted, for "Needs a team key".
    var ownKeyRefusals: OwnKeyRefusals = .shared
    /// How a read is asked again after Apple's server failed (tests:
    /// `.immediate` or `.never`).
    var readRetry: AppStoreConnectReadRetry = .standard
    /// The key's token, reused until shortly before it expires.
    var tokens: AppStoreConnectTokenCache = .shared
    /// How a part of a file that didn't get through is sent again.
    var partRetry: AppStoreConnectPartRetry = .standard
    /// The reads on their way, shared by whoever copies this client. The
    /// window's clients all use `.shared`.
    var reads = AppStoreConnectReads()
    /// Whether the reads several sections share may be a few minutes old
    /// (`sharingReads`). Off unless asked: a push, a tool an assistant
    /// calls and the review's state read what's there now.
    private(set) var takesKeptReads = false
    /// How many requests go at the same time; nil sets no limit.
    var slots: AppStoreConnectReadSlots?
    /// Where the sections' reads wait when Apple asks for fewer requests;
    /// nil when a refusal is always an error.
    var waits: AppleWaitCenter?
    /// The section whose reads wait there (`waiting(as:)`).
    var waitingSection: AppWorkspaceSection?

    /// This client for what a section shows: the app's versions, app infos
    /// and their texts come from what another section just read, if one did.
    var sharingReads: AppStoreConnectClient {
        var client = self
        client.takesKeptReads = true
        return client
    }

    /// This client for a push that's handed a section's: nothing kept, and
    /// nothing that waits but the push itself.
    var askingApple: AppStoreConnectClient {
        var client = self
        client.takesKeptReads = false
        client.waitingSection = nil
        return client
    }

    /// This client with its requests in `slots`.
    func limited(to slots: AppStoreConnectReadSlots) -> AppStoreConnectClient {
        var client = self
        client.slots = slots
        return client
    }

    /// Every resource of a collection endpoint, following `links.next` until
    /// the last page.
    func allPages<Attributes>(
        of path: String, query: [URLQueryItem] = [], as kind: AppStoreConnectReadKind = .section
    ) async throws -> [AppStoreConnectResource<Attributes>] {
        var next: URL? = url(path, query: query)
        var resources: [AppStoreConnectResource<Attributes>] = []
        while let pageURL = next {
            let page: AppStoreConnectPage<Attributes> = try await get(pageURL, as: kind)
            resources += page.data
            next = page.links?.next
        }
        return resources
    }

    func get<Response: Decodable>(_ url: URL, as kind: AppStoreConnectReadKind = .section) async throws -> Response {
        var request = URLRequest(url: url)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        let data = try await perform(request, as: kind).data
        do {
            return try JSONDecoder().decode(Response.self, from: data)
        } catch {
            throw AppStoreConnectError.unexpectedPayload
        }
    }

    func url(_ path: String, query: [URLQueryItem] = []) -> URL {
        let url = Self.baseURL.appending(path: path)
        return query.isEmpty ? url : url.appending(queryItems: query)
    }
}
