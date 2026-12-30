//
//  PromotedPurchaseRow.swift
//  Atlas
//

import Foundation

/// One promoted purchase on the page: its picture, name, what it is and
/// costs, and where it stands.
struct PromotedPurchaseRow: Identifiable, Hashable, Sendable {
    var owner: PromotedPurchaseOwner
    var name: String
    /// "Everything, for a year · $39.99".
    var line: String
    var picture: PromotedPictureSource
    var status: PromotedPurchaseStatus
    var isHiddenByDefault = false
    /// Its place after the push, from 1; nil for one that leaves.
    var position: Int?
    /// Its place before, when a new order moved it.
    var formerPosition: Int?

    var id: PromotedPurchaseOwner { owner }
    var text: PromotedStatusText { PromotedStatusText(status: status, isHiddenByDefault: isHiddenByDefault) }
    var isLeaving: Bool { status == .leaving }

    var isRejected: Bool {
        if case .rejected = status { return true }
        return false
    }

    /// "Lumen Plus Annual, In review, 2 of 3. Everything, for a year ·
    /// $39.99. Apple is looking at the picture. …": name, state, count.
    func accessibilityLabel(count: Int) -> String {
        let place = position.map {
            String(localized: "\($0) of \(count)", comment: "kind:accessibility-label · a promoted purchase's place in the order")
        }
        let head = [name, text.pill.text, place].compactMap(\.self).joined(separator: ", ")
        return ([head, line] + [text.note].compactMap(\.self)).filter { !$0.isEmpty }.joined(separator: ". ")
    }
}
