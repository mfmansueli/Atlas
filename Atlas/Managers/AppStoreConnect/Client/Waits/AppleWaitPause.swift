//
//  AppleWaitPause.swift
//  Atlas
//

import Foundation

/// One request `AppStoreConnectReadRetry` holds back for a limit per
/// minute: only who asked for it waits.
struct AppleWaitPause: Hashable, Sendable {
    let keyID: String
    let url: URL
}
