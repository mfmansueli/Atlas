//
//  StepwisePushTransport.swift
//  AtlasTests
//

import Foundation
import Synchronization
@testable import Atlas

/// A push transport whose reads change as App Store Connect fills a new
/// version in: each path answers its list in order, the last one again and
/// again. Writes answer from `responses`.
final class StepwisePushTransport: PushTransport {
    private let state: Mutex<(sent: [PushRequest], fetched: [String])>
    private let answers: [String: [Data]]
    private let responses: [String: Data]

    init(answers: [String: [Data]], responses: [String: Data]) {
        state = Mutex(([], []))
        self.answers = answers
        self.responses = responses
    }

    var sent: [PushRequest] { state.withLock { $0.sent } }
    var fetched: [String] { state.withLock { $0.fetched } }

    func send(_ request: PushRequest) async throws -> AppStoreConnectResponse {
        state.withLock { $0.sent.append(request) }
        return AppStoreConnectResponse(data: responses[request.path] ?? Data(), rateLimit: nil)
    }

    func fetch(_ path: String) async throws -> AppStoreConnectResponse {
        let count = state.withLock { state in
            state.fetched.append(path)
            return state.fetched.count { $0 == path }
        }
        let list = answers[path] ?? []
        return AppStoreConnectResponse(data: list.isEmpty ? Data("{}".utf8) : list[min(count, list.count) - 1], rateLimit: nil)
    }
}
