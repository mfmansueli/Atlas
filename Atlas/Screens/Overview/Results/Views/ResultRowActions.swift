//
//  ResultRowActions.swift
//  Atlas
//

import Foundation

/// What a Results row's buttons do (board 98), given by the card.
struct ResultRowActions {
    var keep: (ResultEntry) -> Void = { _ in }
    /// Opens the level 3 confirmation; nothing is queued yet.
    var restore: (ResultEntry) -> Void = { _ in }
    var details: (ResultEntry) -> Void = { _ in }
    /// The waiting row's Submit for Review…: the Submit sheet.
    var submit: () -> Void = {}
    /// "290 other changes went live in these days · Show".
    var showOthers: () -> Void = {}
    /// A price after its first week: Pricing → Results.
    var openPricing: () -> Void = {}
}
