//
//  HeldHTTPTransport.swift
//  AtlasTests
//

import Foundation
import Synchronization
@testable import Atlas

/// Holds every request until `open()`, so a test knows who asked what
/// before any answer comes. No time has to pass.
final class HeldHTTPTransport: HTTPTransport {
    private struct State {
        var isOpen = false
        var arrived = 0
        var cancelled = 0
        var running = 0
        var mostRunning = 0
    }

    private let state = Mutex(State())
    private let base: FakeHTTPTransport

    init(_ responses: [CannedHTTPResponse] = [], routes: [(text: String, response: CannedHTTPResponse)] = []) {
        base = FakeHTTPTransport(responses, routes: routes)
    }

    /// Every request that got here, answered or not.
    var arrived: Int { state.withLock { $0.arrived } }
    /// The ones cancelled while they were held.
    var cancelled: Int { state.withLock { $0.cancelled } }
    /// The most there were at the same time.
    var mostRunning: Int { state.withLock { $0.mostRunning } }
    /// The ones answered.
    var requests: [URLRequest] { base.requests }

    /// Lets the held requests through, and those after them.
    func open() {
        state.withLock { $0.isOpen = true }
    }

    func send(_ request: URLRequest) async throws -> (Data, URLResponse) {
        state.withLock { state in
            state.arrived += 1
            state.running += 1
            state.mostRunning = max(state.mostRunning, state.running)
        }
        defer { state.withLock { $0.running -= 1 } }
        while !state.withLock({ $0.isOpen }) {
            guard !Task.isCancelled else {
                state.withLock { $0.cancelled += 1 }
                throw URLError(.cancelled)
            }
            await Task.yield()
        }
        return try await base.send(request)
    }

    /// Lets the other tasks run until `isDone`.
    static func until(isolation _: isolated (any Actor)? = #isolation, _ isDone: () -> Bool) async {
        while !isDone() {
            await Task.yield()
        }
    }
}
