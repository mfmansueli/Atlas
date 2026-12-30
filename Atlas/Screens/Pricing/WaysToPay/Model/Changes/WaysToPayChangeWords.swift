//
//  WaysToPayChangeWords.swift
//  Atlas
//

import Foundation

/// What Review & Push says of a Ways to Pay change: from what to what, the
/// line under the row, what it does to App Store Connect's prices, and the
/// countries or steps it opens to.
struct WaysToPayChangeWords {
    var old: String
    var new: String
    var detail: String
    var note: String?
    var fields: [PendingChangePart] = []
}
