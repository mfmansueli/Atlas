//
//  ChangeLiveDates.swift
//  Atlas
//

import Foundation
import Synchronization

/// When pushed changes went live (board 98): a version's texts and
/// screenshots on the day the version went live after App Review, as
/// `ReleaseStore` first saw it live or rolling out; everything else
/// (prices, Promotional Text, in-app texts) on the day it was pushed. A
/// change is read for 28 days from that day, not from the push.
///
/// What isn't known stays the push date: a version Atlas never saw go
/// live (found live already, or replaced by a newer one) counts from the
/// push, as before. Only a version still on its way, as last seen, holds
/// its changes back as waiting to go live.
struct ChangeLiveDates: Hashable, Sendable {
    /// When each version went live, by version ID.
    var versionLive: [String: Date] = [:]
    /// Each app's version as last seen: its ID, and whether it's live.
    var current: [StoreApp.ID: Current] = [:]

    struct Current: Hashable, Sendable {
        var versionID: String
        var versionString: String
        var isLive: Bool
    }

    /// When a change went live, or the version it waits for.
    enum Live: Hashable, Sendable {
        case since(Date)
        case waiting(versionID: String, versionString: String)
    }

    /// Push dates only: what every reading used before board 98.
    static let pushDates = ChangeLiveDates()

    /// `versionID`'s change pushed at `pushedAt`: live with its version, or
    /// on the push when it isn't held by one.
    func live(versionID: String?, appID: StoreApp.ID, pushedAt: Date) -> Live {
        guard let versionID else { return .since(pushedAt) }
        if let date = versionLive[versionID] { return .since(max(date, pushedAt)) }
        if let current = current[appID], current.versionID == versionID, !current.isLive {
            return .waiting(versionID: versionID, versionString: current.versionString)
        }
        return .since(pushedAt)
    }

    // MARK: - What every reading shares

    private static let shared = Mutex(ChangeLiveDates())

    /// The dates `ReleaseStore` last published, for the readings that
    /// don't pass their own (Analytics' After Changes, MCP).
    static var current: ChangeLiveDates {
        shared.withLock { $0 }
    }

    static func publish(_ dates: ChangeLiveDates) {
        shared.withLock { $0 = dates }
    }
}
