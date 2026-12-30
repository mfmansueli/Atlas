//
//  SampleApps+Links.swift
//  Atlas
//

import Foundation

/// What of the made-up apps exists nowhere but in the sample.
extension SampleApps {
    /// Lumen Journal in a sentence.
    static let shortName = "Lumen"

    /// One of Lumen's own addresses, which no website answers.
    static func isMadeUp(_ url: URL) -> Bool {
        url.scheme == "lumen" || (url.host() ?? "").split(separator: ".").contains("lumen")
    }
}
