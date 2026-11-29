//
//  NextUpSource.swift
//  Atlas
//

import Foundation

/// One place Next up reads what waits on the person (board 97): the
/// submission blockers, App Review risks, changes left in Review & Push,
/// open suggestions, Analytics findings, review replies. Each source is a
/// value holding what it read, so the builder stays pure and testable.
///
/// To add a source (e.g. accepted Grow plan steps), conform a value to it
/// and add it in `NextUpGatherer.sources(for:)` (or `extraSources`).
protocol NextUpSource: Sendable {
    /// The items this source has for the app, in any order.
    func entries(in context: NextUpContext) -> [NextUpEntry]
}
