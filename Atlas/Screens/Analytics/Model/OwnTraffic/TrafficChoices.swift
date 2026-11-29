//
//  TrafficChoices.swift
//  Atlas
//

import Foundation

/// What the person answered to "Is this you?" for one app (board 96):
/// territories left out of Atlas's totals, and territories they said are
/// real traffic, which Atlas never asks about again. ISO alpha-2, kept on
/// this Mac only.
struct TrafficChoices: Hashable, Sendable, Codable {
    var leftOut: [String] = []
    var keptIn: [String] = []

    var isEmpty: Bool { leftOut.isEmpty && keptIn.isEmpty }

    /// Territories the detector doesn't ask about: left out already, or
    /// called real.
    var answered: Set<String> { Set(leftOut).union(keptIn) }

    mutating func leaveOut(_ code: String) {
        let code = code.uppercased()
        keptIn.removeAll { $0 == code }
        if !leftOut.contains(code) { leftOut = (leftOut + [code]).sorted() }
    }

    mutating func includeAgain(_ code: String) {
        leftOut.removeAll { $0 == code.uppercased() }
    }

    mutating func keepIn(_ code: String) {
        let code = code.uppercased()
        leftOut.removeAll { $0 == code }
        if !keptIn.contains(code) { keptIn = (keptIn + [code]).sorted() }
    }

    /// Undo of "It's Real Traffic": Atlas may ask again.
    mutating func forgetKeptIn(_ code: String) {
        keptIn.removeAll { $0 == code.uppercased() }
    }
}
