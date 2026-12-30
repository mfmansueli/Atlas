//
//  VersionBarTone.swift
//  Atlas
//

import SwiftUI

/// What the bar over a version's page is about (README-DS §20): something
/// to read, something the person can write or do, or a version that's with
/// Apple or came back from it.
enum VersionBarTone: Hashable, Sendable {
    case read
    case write
    case withApple

    var background: Color {
        switch self {
        case .read: Palette.raised
        case .write: Palette.accentTint
        case .withApple: Palette.warnTint
        }
    }

    /// Only the bar to read is a card on the page; the tinted ones lie flat.
    var depth: Depth {
        switch self {
        case .read: .card
        case .write, .withApple: .flat
        }
    }
}
