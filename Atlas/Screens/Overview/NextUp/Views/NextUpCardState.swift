//
//  NextUpCardState.swift
//  Atlas
//

import Foundation

/// What the Next up card shows (board 97): a grey skeleton while the
/// app's facts are read, the list (or “Nothing needs you”), or the last
/// list with the time it's from when Apple didn't answer.
enum NextUpCardState: Hashable, Sendable {
    case loading(appName: String)
    case ready(NextUpSnapshot)
    case failed(NextUpSnapshot, listedAt: Date)

    var snapshot: NextUpSnapshot? {
        switch self {
        case .loading: nil
        case let .ready(snapshot), let .failed(snapshot, _): snapshot
        }
    }
}
