//
//  QueuedCountryPrice.swift
//  Atlas
//

import Foundation

/// A country's price as it waits in Review & Push, read back from the
/// queue: what it becomes, whether that's Apple's automatic price, who set
/// it, and whether it only takes a scheduled price away.
struct QueuedCountryPrice: Hashable, Sendable {
    var price: Decimal
    var isAutomatic: Bool
    var source: ChangeSource
    var cancelsScheduled = false
    /// An in-app purchase's day it starts, "2027-02-01": what's scheduled
    /// there before that day stays until then. Nil: right away, or a
    /// subscription's, which has room for one scheduled price.
    var startDay: String?
}
