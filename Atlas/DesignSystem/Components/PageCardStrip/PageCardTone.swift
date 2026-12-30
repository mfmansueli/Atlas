//
//  PageCardTone.swift
//  Atlas
//

import SwiftUI

/// What a page card's status line means, which picks its colour (README-DS
/// §1): purple is what the assistant brought, the accent what waits for a
/// push, amber and green are state, grey is neutral.
enum PageCardTone: Hashable, Sendable {
    /// "3 suggested": suggestions from the assistant wait.
    case ai
    /// "3 not pushed": changes waiting in Review & Push.
    case accent
    /// "2 need you", "Fewer open the page · crashes up".
    case warning
    /// "Ready".
    case ok
    /// Facts without a verdict: "1,284 subscribers".
    case neutral

    var color: Color {
        switch self {
        case .ai: Palette.ai
        case .accent: Palette.accentText
        case .warning: Palette.warn
        case .ok: Palette.ok
        case .neutral: Palette.label2
        }
    }
}
