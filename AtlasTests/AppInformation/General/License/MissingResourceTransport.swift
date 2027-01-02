//
//  MissingResourceTransport.swift
//  AtlasTests
//

import Foundation
import Synchronization
@testable import Atlas

/// An App Store Connect that has nothing at any path it's asked for (404)
/// and takes every write.
final class MissingResourceTransport: PushTransport {
    private let state = Mutex<[PushRequest]>([])

    var sent: [PushRequest] { state.withLock(\.self) }

    func send(_ request: PushRequest) async throws -> AppStoreConnectResponse {
        state.withLock { $0.append(request) }
        return AppStoreConnectResponse(data: Data(#"{"data":{"id":"made"}}"#.utf8), rateLimit: nil)
    }

    func fetch(_ path: String) async throws -> AppStoreConnectResponse {
        throw AppStoreConnectError.notFound(detail: path)
    }
}
