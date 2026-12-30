//
//  SampleGuardTransport.swift
//  Atlas
//

import Foundation
import OSLog
import Synchronization

/// Where a request to App Store Connect would go in the Sample App: nowhere.
/// Its pushes are kept in `SampleLedger`, so one arriving here is a mistake:
/// it fails and is counted, and the tests expect none (README-DS §29).
final class SampleGuardTransport: PushTransport {
    private let refused = Mutex(0)

    /// Requests something tried to make.
    var refusedCount: Int { refused.withLock { $0 } }

    func send(_ request: PushRequest) async throws -> AppStoreConnectResponse {
        throw refuse(request.path)
    }

    func fetch(_ path: String) async throws -> AppStoreConnectResponse {
        throw refuse(path)
    }

    private func refuse(_ path: String) -> AppStoreConnectError {
        refused.withLock { $0 += 1 }
        Logger(subsystem: "com.lima.atlas", category: "Sample").fault("The sample asked App Store Connect for \(path, privacy: .public)")
        return .invalidResponse
    }
}
