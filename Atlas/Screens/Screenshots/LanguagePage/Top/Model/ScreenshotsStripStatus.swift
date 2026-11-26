//
//  ScreenshotsStripStatus.swift
//  Atlas
//

import Foundation

/// The line under a card's name in Screenshots' strip, with its colour.
struct ScreenshotsStripStatus: Hashable, Sendable {
    let text: String
    let tone: PageCardTone
}
