//
//  AppStoreConnectPartRetry.swift
//  Atlas
//

import Foundation

/// How a part of a file is sent again after it didn't get through. Apple
/// takes a part again at any time until the upload is committed, so a
/// connection that drops for a moment, no answer in time or a failure of
/// Apple's upload host costs one part, not the file. What Apple refuses
/// (4xx: an upload link past its time) isn't sent again.
struct AppStoreConnectPartRetry: Sendable {
    /// The wait before each new try, in order: one try more per pause.
    var pauses: [Duration]
    var sleep: @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) }

    /// Three more tries, about 15 seconds in all: enough for Wi-Fi to come
    /// back.
    static let standard = AppStoreConnectPartRetry(pauses: [.seconds(1), .seconds(4), .seconds(10)])
    /// Tests: the same tries, without waiting.
    static let immediate = AppStoreConnectPartRetry(pauses: [.zero, .zero, .zero])
    /// One try only.
    static let never = AppStoreConnectPartRetry(pauses: [])

    /// Sends the part, again after each pause while it doesn't get
    /// through; the last failure is thrown. Cancelling stops the waiting.
    func run(_ part: () async throws -> Void) async throws {
        for pause in pauses {
            do {
                return try await part()
            } catch where Self.canSendAgain(error) {
                try await sleep(pause)
            }
        }
        try await part()
    }

    static func canSendAgain(_ error: any Error) -> Bool {
        if let error = error as? URLError { return error.code != .cancelled }
        return (error as? AppStoreConnectError)?.isServerFailure ?? false
    }
}
