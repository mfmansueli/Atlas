//
//  WaysToPayPart.swift
//  Atlas
//

import Foundation

/// One way to pay as App Store Connect has it, or why it couldn't be read.
/// The two aren't the same as "off": a card never offers to set up what may
/// be on already.
enum WaysToPayPart<Value: Hashable & Sendable>: Hashable, Sendable {
    case read(Value)
    case unread(AppleErrorCopy)

    var value: Value? {
        if case let .read(value) = self { return value }
        return nil
    }

    var failure: AppleErrorCopy? {
        if case let .unread(copy) = self { return copy }
        return nil
    }
}
