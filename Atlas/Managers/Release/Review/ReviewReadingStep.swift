//
//  ReviewReadingStep.swift
//  Atlas
//

import Foundation

/// The parts `ReviewSnapshotReader` reads side by side, each told as it's
/// done: a part that couldn't be read is done too.
enum ReviewReadingStep: Hashable, Sendable, CaseIterable {
    /// What Apple already has.
    case submissions
    case purchases
    /// Custom product pages and page tests.
    case pages
    /// Header and search artwork, and retention messages.
    case extras
}
