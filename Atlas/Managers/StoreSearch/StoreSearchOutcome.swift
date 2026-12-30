//
//  StoreSearchOutcome.swift
//  Atlas
//

import Foundation

/// What asking for one word came to.
enum StoreSearchOutcome: Hashable, Sendable {
    case found(StoreSearchAnswer)
    /// Not asked now: Apple asked for a pause (`isRefused`), or this
    /// minute's requests are used up. It can be asked again in a minute.
    case waits(isRefused: Bool)
    /// No connection, or an answer that couldn't be read.
    case failed
}
