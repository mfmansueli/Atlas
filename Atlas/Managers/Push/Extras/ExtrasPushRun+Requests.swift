//
//  ExtrasPushRun+Requests.swift
//  Atlas
//

import Foundation

extension ExtrasPushRun {
    /// Makes one API call within the hourly budget: it waits out a used up
    /// hour first, and a 429 pauses (a minute, or until the next hour:
    /// `RateLimitRefusals`) and tries again, a few times at most.
    func call<Result>(_ operation: () async throws -> Result) async throws -> Result {
        var refusals = 0
        var short = RateLimitRefusals()
        while true {
            try await waitForBudget()
            do {
                let result = try await operation()
                environment.rate.note(nil)
                return result
            } catch AppStoreConnectError.rateLimited {
                if short.isShort(reported: environment.rate.reportedRemaining) {
                    environment.rate.note(nil)
                    shortPauseUntil = environment.now().addingTimeInterval(RateLimitRefusals.shortWait)
                    continue
                }
                environment.rate.note(AppStoreConnectRateLimit(limit: environment.rate.rateLimit.limit, remaining: 0))
                refusals += 1
                if refusals > environment.rateLimitRetries { throw AppStoreConnectError.rateLimited }
            } catch {
                environment.rate.note(nil)
                throw error
            }
        }
    }

    /// Pauses while Apple asks for a minute, and until the next hour while
    /// no requests are left. Cancel Remaining ends the wait.
    private func waitForBudget() async throws {
        while let resume = shortPauseUntil {
            guard environment.now() < resume else {
                shortPauseUntil = nil
                break
            }
            if isCancelling { throw CancellationError() }
            try await environment.sleep(.seconds(1))
        }
        while environment.rate.rateLimit.remaining <= 0 {
            let resume = pausedUntil ?? environment.rate.nextHour()
            pausedUntil = resume
            while environment.now() < resume {
                if isCancelling { throw CancellationError() }
                try await environment.sleep(.seconds(1))
            }
            if environment.rate.rateLimit.remaining <= 0 { environment.rate.startNewHour() }
            pausedUntil = nil
        }
    }

    /// The row status for an error. Offline and a refused key stop the
    /// rest of the push.
    func status(for error: any Error) -> ExtrasPushStatus {
        switch error {
        case let failure as ExtrasPushFailure:
            return .failed(failure.text)
        case is CancellationError:
            return .cancelled
        case let error as AppStoreConnectError:
            if error == .unauthorized || error == .invalidPrivateKey { stopReason = String(localized: "Not sent · the API key was refused") }
            return .failed(Self.notPushed(error))
        case let error as URLError where Self.offlineCodes.contains(error.code):
            let reason = String(localized: "Not sent · offline")
            stopReason = reason
            return .failed(reason)
        default:
            return .failed(Self.notPushed(error))
        }
    }

    /// A row's whole message for an error that isn't Atlas's own: what
    /// happened and what to do, Apple's text after "Details:".
    static func notPushed(_ error: any Error) -> String {
        AppleErrorCopy(String(localized: "The file wasn’t pushed.", comment: "kind:error"), error: error).text
    }

    /// An error as one short sentence ending in a period, with Apple's
    /// code and detail when it sent them: the detail inside an Atlas
    /// sentence ("Couldn’t place it (…)").
    static func describe(_ error: any Error) -> String {
        let text = (error as? AppStoreConnectError)?.pushFailureText ?? error.localizedDescription
        return text.hasSuffix(".") ? text : text + "."
    }

    static let offlineCodes: Set<URLError.Code> = [
        .notConnectedToInternet, .networkConnectionLost, .cannotFindHost, .cannotConnectToHost, .dnsLookupFailed,
    ]
}
