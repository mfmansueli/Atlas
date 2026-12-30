//
//  PushProgressState+PartError.swift
//  Atlas
//

import Foundation

@MainActor
extension PushProgressState {
    /// Where a country's or language's own request leaves it when it threw:
    /// refused with Apple's reason, or not sent (the hourly limit, no
    /// network). One that timed out may have gone through, so it's never
    /// "Not sent".
    init(partError error: any Error) {
        switch error {
        case AppStoreConnectError.rateLimited:
            self = .notSent
        case let error as AppStoreConnectError:
            self = .failed(PushController.refusalText(error))
        case let error as URLError where error.code != .timedOut && AppleErrorCopy.offlineCodes.contains(error.code):
            self = .notSent
        default:
            self = .failed(PushController.failureText(error))
        }
    }
}
