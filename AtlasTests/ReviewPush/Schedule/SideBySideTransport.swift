//
//  SideBySideTransport.swift
//  AtlasTests
//

import Foundation
import Synchronization
@testable import Atlas

/// Takes a moment for every write, keeps the most in flight at once, and
/// refuses the first write whose body has each text in `refusedOnce`.
final class SideBySideTransport: PushTransport {
    private struct State {
        var sent: [PushRequest] = []
        var refused: Set<String>
        var inFlight = 0
        var mostInFlight = 0
    }

    static let refusal = AppStoreConnectError.rejected(statusCode: 409, code: "ENTITY_ERROR", detail: "Not allowed.")

    private let state: Mutex<State>

    init(refusedOnce: Set<String> = []) {
        state = Mutex(State(refused: refusedOnce))
    }

    var sent: [PushRequest] { state.withLock { $0.sent } }
    var mostInFlight: Int { state.withLock { $0.mostInFlight } }

    func send(_ request: PushRequest) async throws -> AppStoreConnectResponse {
        let body = request.body.flatMap { String(data: $0, encoding: .utf8) } ?? ""
        let isRefused = state.withLock { state in
            state.sent.append(request)
            state.inFlight += 1
            state.mostInFlight = max(state.mostInFlight, state.inFlight)
            guard let text = state.refused.first(where: body.contains) else { return false }
            state.refused.remove(text)
            return true
        }
        try? await Task.sleep(for: .milliseconds(4))
        state.withLock { $0.inFlight -= 1 }
        if isRefused { throw Self.refusal }
        return AppStoreConnectResponse(data: Data(#"{"data":{"type":"made","id":"m1"}}"#.utf8), rateLimit: nil)
    }

    func fetch(_: String) async throws -> AppStoreConnectResponse {
        AppStoreConnectResponse(data: Data("{}".utf8), rateLimit: nil)
    }
}
