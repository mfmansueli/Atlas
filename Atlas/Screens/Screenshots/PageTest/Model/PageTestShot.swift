//
//  PageTestShot.swift
//  Atlas
//

import Foundation

/// A screenshot on a version's card: one Apple has, or a file chosen on
/// this Mac.
enum PageTestShot: Hashable, Sendable {
    case live(LiveScreenshot)
    case file(URL)
}
