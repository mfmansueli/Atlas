//
//  Verdict.swift
//  Atlas
//

import Foundation

/// Whether a pushed change worked (README-DS §18.4, boards 98 and 101):
/// a word that always shows, and the pill colour that goes with it. Colour
/// is never the only signal: the word is in the pill, and how sure sits
/// beside it (`VerdictPill`).
enum Verdict: CaseIterable, Hashable, Sendable {
    case better
    case worse
    case same
    /// Live, but too few days read yet.
    case tooEarly
    /// Pushed, waiting for App Review or the release.
    case waitingToGoLive
    /// Under about 10 events: a bound, never a rate (§18.7).
    case tooFew
    /// Queued in Review & Push, not pushed yet.
    case waiting

    var word: String {
        switch self {
        case .better: String(localized: "Better", comment: "kind:pill")
        case .worse: String(localized: "Worse", comment: "kind:pill")
        case .same: String(localized: "Same", comment: "kind:pill")
        case .tooEarly: String(localized: "Too early", comment: "kind:pill")
        case .waitingToGoLive: String(localized: "Waiting to go live", comment: "kind:pill")
        case .tooFew: String(localized: "Too few", comment: "kind:pill")
        case .waiting: String(localized: "Waiting", comment: "kind:pill")
        }
    }

    /// Better is ok, Worse is warn (never red: nothing failed), waiting is
    /// the accent of “changed, not live”, the rest neutral.
    var pillStyle: PillStyle {
        switch self {
        case .better: .ok
        case .worse: .warning
        case .same, .tooEarly, .tooFew: .neutral
        case .waitingToGoLive, .waiting: .accent
        }
    }
}
