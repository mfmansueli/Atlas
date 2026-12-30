//
//  QueuedVersionPacing.swift
//  Atlas
//

import Foundation

/// How long a push waits for what App Store Connect makes along with a
/// version it just created: its languages, copied from the version before,
/// its app info and its screenshots aren't always there on the first read.
struct QueuedVersionPacing: Hashable, Sendable {
    /// The wait before each read after the first.
    var looks: [Duration]

    /// About a minute in all.
    static let standard = QueuedVersionPacing(looks: [.seconds(2), .seconds(4), .seconds(8), .seconds(15), .seconds(30)])
    /// Tests and DEBUG scenes: no waiting.
    static let immediate = QueuedVersionPacing(looks: [.zero, .zero])

    /// Reads until `read` has what's asked for, at most once per look
    /// after the first; nil when it never came. `read` gets which read it
    /// is, from 0.
    @MainActor
    func first<Value>(_ read: @MainActor (Int) async throws -> Value?) async throws -> Value? {
        if let value = try await read(0) { return value }
        for (index, look) in looks.enumerated() {
            try await Task.sleep(for: look)
            if let value = try await read(index + 1) { return value }
        }
        return nil
    }
}
