//
//  CountBadgeTone.swift
//  Atlas
//

import SwiftUI

/// What a count badge counts (README-DS §5, §18.3), which picks its
/// colours; the capsule is the same for all.
enum CountBadgeTone: Sendable, CaseIterable {
    /// Purple: suggestions waiting for you.
    case suggestions
    /// Grey: anything else, e.g. Analytics findings to read.
    case neutral
    /// Amber: things that block App Review (warn-mark fill, dark text).
    /// Wins over the purple count when a place has both.
    case blocker

    /// `onSelection`: on an accent-filled row, where grey turns to white on
    /// 20% white like `Pill`. Purple and amber keep their meaning there and
    /// get a `SelectionRing`.
    func foreground(onSelection: Bool = false) -> Color {
        switch self {
        case .suggestions: Palette.aiFillLabel
        case .neutral: onSelection ? .white : Palette.label
        case .blocker: Palette.warnMarkLabel
        }
    }

    func background(onSelection: Bool = false) -> Color {
        switch self {
        case .suggestions: Palette.aiFill
        case .neutral: onSelection ? .white.opacity(0.2) : Palette.fill3
        case .blocker: Palette.warnMark
        }
    }

    /// The one badge a place shows: its blockers when it has any (they
    /// win over the purple count), else its suggestions; nil when neither.
    static func shown(blockers: Int, suggestions: Int) -> (count: Int, tone: CountBadgeTone)? {
        if blockers > 0 { return (blockers, .blocker) }
        if suggestions > 0 { return (suggestions, .suggestions) }
        return nil
    }
}
