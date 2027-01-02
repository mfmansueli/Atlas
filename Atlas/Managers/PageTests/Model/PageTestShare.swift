//
//  PageTestShare.swift
//  Atlas
//

import Foundation

/// How the page's visitors split: the page now keeps the rest, and the
/// versions share the test's part evenly, as Apple does.
struct PageTestShare: Hashable, Sendable {
    var traffic: Int
    var versions: Int

    /// Of the page now, in percent.
    var page: Double { versions == 0 ? 100 : Double(100 - traffic) }
    /// Of each version, in percent.
    var version: Double { versions == 0 ? 0 : Double(traffic) / Double(versions) }

    /// "25%", "16.7%".
    static func text(_ percent: Double) -> String {
        (percent / 100).formatted(.percent.precision(.fractionLength(0...1)))
    }

    /// "25", "16.7", for a sentence VoiceOver reads.
    static func number(_ percent: Double) -> String {
        percent.formatted(.number.precision(.fractionLength(0...1)))
    }
}
