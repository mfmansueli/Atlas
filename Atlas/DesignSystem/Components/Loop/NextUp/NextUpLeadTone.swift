//
//  NextUpLeadTone.swift
//  Atlas
//

import SwiftUI

/// The state a NextUpItem's lead is tinted by (README-DS §18.3): warn for
/// what blocks or needs an answer, accent for what's changed and not
/// pushed, ai for what an assistant or Atlas's checks brought, neutral for
/// the rest; ok and err for results that read back.
enum NextUpLeadTone: CaseIterable, Hashable, Sendable {
    case warn
    case accent
    case ai
    case neutral
    case ok
    case err

    var foreground: Color {
        switch self {
        case .warn: Palette.warn
        case .accent: Palette.accentText
        case .ai: Palette.ai
        case .neutral: Palette.label2
        case .ok: Palette.ok
        case .err: Palette.err
        }
    }

    var background: Color {
        switch self {
        case .warn: Palette.warnTint
        case .accent: Palette.accentTint
        case .ai: Palette.aiSurface
        case .neutral: Palette.fill2
        case .ok: Palette.okTint
        case .err: Palette.errTint
        }
    }

    /// AI's lead has its edge, as a suggestion does; the others only under
    /// Increase Contrast.
    func edge(increasedContrast: Bool) -> Color? {
        if self == .ai { return Palette.aiEdge }
        return increasedContrast ? foreground : nil
    }
}
