//
//  PromotedPurchaseChangeKind.swift
//  Atlas
//

import Foundation

/// The four things a push can do to an app's promoted purchases. The raw
/// value is part of the change's ID.
enum PromotedPurchaseChangeKind: String, CaseIterable, Hashable, Sendable {
    /// Promote one, with its picture.
    case add
    /// Another picture for one already promoted.
    case picture
    case stop
    /// Everything's order, however many rows moved.
    case order
}
