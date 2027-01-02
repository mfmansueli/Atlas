//
//  ScreenshotPushRun+Requests.swift
//  Atlas
//

import Foundation

extension ScreenshotPushRun {
    /// Sends an API request within the hourly budget: it waits out a used
    /// up hour first, and a 429 pauses (a minute, or until the next hour:
    /// `RateLimitRefusals`) and tries again.
    func send(_ request: PushRequest) async throws -> AppStoreConnectResponse {
        try await withinBudget({ try await self.environment.transport.send(request) }, rateLimit: \.rateLimit)
    }

    func fetch(_ path: String) async throws -> AppStoreConnectResponse {
        try await withinBudget({ try await self.environment.transport.fetch(path) }, rateLimit: \.rateLimit)
    }

    /// Makes one App Asset Library call within the same budget.
    func call<Result>(_ operation: () async throws -> Result) async throws -> Result {
        try await withinBudget(operation) { _ in nil }
    }

    private func withinBudget<Result>(
        _ request: () async throws -> Result, rateLimit: (Result) -> AppStoreConnectRateLimit?
    ) async throws -> Result {
        var refusals = RateLimitRefusals()
        while true {
            try await waitForBudget()
            do {
                let response = try await request()
                environment.rate.note(rateLimit(response))
                return response
            } catch AppStoreConnectError.rateLimited {
                if refusals.isShort(reported: environment.rate.reportedRemaining) {
                    environment.rate.note(nil)
                    shortPauseUntil = environment.now().addingTimeInterval(RateLimitRefusals.shortWait)
                } else {
                    environment.rate.note(AppStoreConnectRateLimit(limit: environment.rate.rateLimit.limit, remaining: 0))
                }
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
    func status(for error: any Error, replaces: Bool) -> ScreenshotUploadStatus {
        switch error {
        case let failure as ScreenshotPushFailure:
            return .failed(failure.text(replaces: replaces))
        case is CancellationError:
            return .cancelled
        case is QueuedVersionPlaceholder.NotCreated, is QueuedVersionPlaceholder.CreationFailed, is QueuedVersionPlaceholder.PageNotMade,
             is AppStoreVersionTaken:
            // Its version or its page isn't there: nothing went wrong with
            // the image.
            return .notSent(error.localizedDescription)
        case let error as AppStoreConnectError:
            if error == .unauthorized || error == .invalidPrivateKey { stopReason = String(localized: "Not sent · the API key was refused") }
            return .failed(Self.notPushed(error, replaces: replaces))
        case let error as URLError where Self.offlineCodes.contains(error.code):
            stopReason = String(localized: "Not sent · offline")
            return .notSent(String(localized: "Not sent · offline"))
        default:
            return .failed(Self.notPushed(error, replaces: replaces))
        }
    }

    /// A row's whole message for an error that isn't Atlas's own: what
    /// happened, what stays, then Apple's text after "Details:".
    static func notPushed(_ error: any Error, replaces: Bool) -> String {
        let copy = AppleErrorCopy(String(localized: "The image wasn’t pushed.", comment: "kind:error"), error: error)
        let summary = ScreenshotPushFailure.request(detail: copy.summary).text(replaces: replaces)
        return AppleErrorCopy(summary: summary, details: copy.details).text
    }

    /// The images went, and the set kept its old order.
    static func notReordered(_ error: any Error) -> String {
        AppleErrorCopy(
            summary: String(localized: "The set’s order didn’t change. Push again to retry.", comment: "kind:error · a screenshot push"),
            details: AppleErrorCopy.details(for: error)
        ).text
    }

    /// An error in its own words, for Details.
    static func describe(_ error: any Error) -> String {
        let text = (error as? AppStoreConnectError)?.pushFailureText ?? error.localizedDescription
        return text.hasSuffix(".") ? text : text + "."
    }

    static let offlineCodes: Set<URLError.Code> = [
        .notConnectedToInternet, .networkConnectionLost, .cannotFindHost, .cannotConnectToHost, .dnsLookupFailed,
    ]
}
