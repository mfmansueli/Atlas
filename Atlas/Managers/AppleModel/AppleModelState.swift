//
//  AppleModelState.swift
//  Atlas
//

import Foundation

/// Whether Apple's on-device model can write on this Mac (README-DS §27.1).
/// macOS downloads and prepares it by itself, so there's no progress to
/// show, only that it isn't there yet.
enum AppleModelState: Hashable, Sendable {
    /// It writes now.
    case ready
    /// macOS is still preparing it. It can be chosen; it starts working
    /// on its own.
    case gettingReady
    /// Apple Intelligence is turned off in System Settings.
    case off
    /// This Mac can't run Apple Intelligence.
    case unsupported
    /// macOS says it can't be used, for a reason Atlas doesn't know.
    case unavailable

    /// Whether "Apple, on this Mac" can be chosen.
    var canBeChosen: Bool { self == .ready || self == .gettingReady }

    /// The pill beside the choice; nil when a line says it instead.
    var badge: String? {
        switch self {
        case .ready: String(localized: "Ready", comment: "kind:badge · Apple’s model can write")
        case .gettingReady: String(localized: "Getting ready", comment: "kind:badge · Apple’s model is being prepared by macOS")
        case .off, .unsupported, .unavailable: nil
        }
    }

    /// Why it can't write yet, under the choice.
    var line: String? {
        switch self {
        case .ready:
            nil
        case .gettingReady:
            String(
                localized: "macOS is still preparing Apple’s model. You can continue; it starts working on its own.",
                comment: "kind:description · Apple’s model isn’t ready yet"
            )
        case .off:
            String(localized: "Apple Intelligence is off on this Mac.", comment: "kind:description · Apple’s model can’t be chosen")
        case .unsupported:
            String(localized: "This Mac can’t run Apple Intelligence.", comment: "kind:description · Apple’s model can’t be chosen")
        case .unavailable:
            String(localized: "macOS says Apple’s model can’t be used right now.", comment: "kind:description · Apple’s model can’t be chosen")
        }
    }
}
