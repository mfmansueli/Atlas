//
//  LiveKeyChecker.swift
//  Atlas
//

import Foundation

/// The real `KeyChecker`: two signed requests.
///
/// 1. `GET /v1/apps?limit=200`, timed, counts the apps the key sees. A 401
///    or 403 here means the key can't be used.
/// 2. `GET /v1/salesReports` with a placeholder vendor number. The API has
///    no endpoint that names a key's role, but it refuses this request with
///    403 when the role can't read Sales and Trends; any other refusal
///    (such as the unknown vendor number) means the role got past that check.
///    An individual key isn't asked: Apple's documentation says it can't
///    read sales or finance reports.
struct LiveKeyChecker: KeyChecker {
    var transport: any HTTPTransport = URLSession.shared
    var now: @Sendable () -> Date = { Date() }
    var readRetry = AppStoreConnectReadRetry.standard

    static let appsPath = "/v1/apps?fields%5Bapps%5D=name&limit=200"
    static let salesProbePath = "/v1/salesReports?filter%5Bfrequency%5D=DAILY&filter%5BreportType%5D=SALES"
        + "&filter%5BreportSubType%5D=SUMMARY&filter%5BvendorNumber%5D=0"

    func check(_ credentials: AppStoreConnectCredentials) async throws -> KeyAccessCheck {
        var client = AppStoreConnectClient(credentials: credentials, transport: transport, now: now)
        client.readRetry = readRetry
        // The check is about the key as it is now, not a token kept from before.
        client.tokens = AppStoreConnectTokenCache()
        let clock = ContinuousClock()
        let start = clock.now
        let response = try await client.fetch(Self.appsPath)
        let elapsed = start.duration(to: clock.now)
        let page = try? JSONDecoder().decode(AppsPage.self, from: response.data)
        return try await KeyAccessCheck(
            appCount: page?.count ?? 0,
            milliseconds: Int((elapsed / .milliseconds(1)).rounded()),
            salesAccess: credentials.kind.canReadSales ? salesAccess(client) : .notAllowed,
            date: now(),
            appNames: page?.data.compactMap(\.attributes?.name)
        )
    }

    private func salesAccess(_ client: AppStoreConnectClient) async throws -> SalesAccess {
        do {
            _ = try await client.fetch(Self.salesProbePath)
            return .readable
        } catch let error as AppStoreConnectError where error.isRoleRefusal {
            return .notAllowed
        } catch AppStoreConnectError.unauthorized {
            throw AppStoreConnectError.unauthorized
        } catch let error as AppStoreConnectError {
            // An agreement to sign says nothing about the role.
            return error.isServerFailure || error.isAgreementRefusal || error == .rateLimited ? .unknown : .readable
        } catch {
            return .unknown
        }
    }

    /// Just enough of the apps page to count it: `meta.paging.total` when
    /// Apple sends it, the page's length otherwise.
    private struct AppsPage: Decodable {
        var data: [AppsPageResource]
        var meta: AppsPageMeta?

        var count: Int { meta?.paging?.total ?? data.count }
    }

    private struct AppsPageResource: Decodable {
        var id: String
        var attributes: AppsPageAttributes?
    }

    private struct AppsPageAttributes: Decodable {
        var name: String?
    }

    private struct AppsPageMeta: Decodable {
        var paging: AppsPagePaging?
    }

    private struct AppsPagePaging: Decodable {
        var total: Int?
    }
}
