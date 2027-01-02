//
//  AppStoreConnectReadSlots.swift
//  Atlas
//

import Foundation

/// How many requests of a section go at the same time. App Information asks
/// a dozen things that don't depend on each other: all at once they'd run
/// into the minute's limit when several apps are read in a row
/// (`AppStoreConnectMinuteCount`). A slot is held only while its request
/// is out: waiting for a limit, or for an answer someone else asked for,
/// takes none.
actor AppStoreConnectReadSlots {
    /// App Information's, for the page, its summary and every app's.
    static let appInformation = AppStoreConnectReadSlots(count: ConcurrentReads.width)

    private var free: Int
    private var waiting: [CheckedContinuation<Void, Never>] = []

    init(count: Int) {
        free = max(1, count)
    }

    /// Runs `request` once a slot is free, in the order asked. Cancelled
    /// while it waits, it gives its turn to the next.
    func use<Value: Sendable>(_ request: @Sendable () async throws -> Value) async throws -> Value {
        await take()
        defer { giveBack() }
        try Task.checkCancellation()
        return try await request()
    }

    private func take() async {
        guard free == 0 else {
            free -= 1
            return
        }
        await withCheckedContinuation { waiting.append($0) }
    }

    private func giveBack() {
        if waiting.isEmpty {
            free += 1
        } else {
            waiting.removeFirst().resume()
        }
    }
}
