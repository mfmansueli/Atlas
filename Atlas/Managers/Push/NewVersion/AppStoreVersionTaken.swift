//
//  AppStoreVersionTaken.swift
//  Atlas
//

import Foundation

/// App Store Connect has the version a push was about to create or write
/// into, and it can't change: nothing is sent to it, and what was written
/// waits in Review & Push.
enum AppStoreVersionTaken: LocalizedError, Hashable {
    /// Its number was already used on the App Store.
    case out(String)
    /// Waiting for review, in review, or approved and not out yet.
    case withApple(String)

    /// It can change again later, without anyone doing anything here.
    var isWithApple: Bool {
        if case .withApple = self { return true }
        return false
    }

    var errorDescription: String? {
        switch self {
        case let .out(versionString):
            String(
                localized: "Version \(versionString) is already out. Give the next version another number.",
                comment: "kind:error · Review & Push, a next version whose number the App Store already had"
            )
        case let .withApple(versionString):
            StoreVersionDraftRules.lockedReason(versionString)
        }
    }
}
