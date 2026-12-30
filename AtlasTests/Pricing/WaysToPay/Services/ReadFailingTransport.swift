//
//  ReadFailingTransport.swift
//  AtlasTests
//

import Foundation
@testable import Atlas

/// Answers reads by path, and fails the ones whose path contains a key of
/// `failures`. Nothing is ever sent.
struct ReadFailingTransport: PushTransport {
    var remote: [String: Data]
    var failures: [String: any Error] = [:]

    func send(_: PushRequest) async throws -> AppStoreConnectResponse {
        throw AppStoreConnectError.invalidResponse
    }

    func fetch(_ path: String) async throws -> AppStoreConnectResponse {
        if let failure = failures.first(where: { path.contains($0.key) }) { throw failure.value }
        guard let data = remote[path] else { throw AppStoreConnectError.notFound(detail: path) }
        return AppStoreConnectResponse(data: data, rateLimit: nil)
    }
}
