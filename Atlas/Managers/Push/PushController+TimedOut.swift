//
//  PushController+TimedOut.swift
//  Atlas
//

import Foundation

extension PushController {
    /// A write that timed out may have been made after Atlas stopped
    /// waiting (on Alba, a new custom product page took over a minute), so
    /// it says so instead of "Not sent".
    static let timedOutText = String(localized: """
    Apple didn’t answer; it may have gone through. Refresh before you retry.
    """)

    /// Failed with `timedOutText` for a timeout and for a server failure
    /// (5xx), with Apple's error in its details: Apple's servers sometimes
    /// give up on a slow write they still finish (a 14-language custom
    /// product page answered `UNEXPECTED_ERROR` after 30 s). Nil for any
    /// other error, a 400 among them: that one was refused.
    static func timedOutStatus(_ error: any Error) -> PushItemStatus? {
        if let error = error as? URLError, error.code == .timedOut { return .failed(timedOutText) }
        if let error = error as? AppStoreConnectError, error.isServerFailure {
            return .failed(AppleErrorCopy(summary: timedOutText, details: AppleErrorCopy.details(for: error)).text)
        }
        return nil
    }

    /// A write that failed this way may have been made anyway: Apple
    /// didn't answer in time, or its server failed (5xx).
    nonisolated static func mayHaveGoneThrough(_ error: any Error) -> Bool {
        if let error = error as? URLError { return error.code == .timedOut }
        return (error as? AppStoreConnectError)?.isServerFailure ?? false
    }
}
