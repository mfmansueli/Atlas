//
//  MCPPriceStart.swift
//  Atlas
//

import Foundation

/// The day an assistant gives new prices (`startDate`), for a subscription,
/// an in-app purchase or the app itself: the same days the sheets offer.
enum MCPPriceStart: Hashable, Sendable {
    /// Left out: prices waiting already keep their day, others start as
    /// soon as Apple allows.
    case asQueued
    /// A day, "2027-02-01"; nil: as soon as Apple allows.
    case starting(String?)

    static let property = MCPToolDefinition.string("""
    The day the new prices start, YYYY-MM-DD from tomorrow on (the app's and an in-app purchase's up to the end of \
    next year); "now" for as soon as Apple allows. People pay today's price until then.
    """)

    @MainActor
    static func read(_ arguments: MCPToolArguments, today: Date) throws -> MCPPriceStart {
        guard let text = try arguments.optionalString("startDate"), !text.trimmingCharacters(in: .whitespaces).isEmpty else { return .asQueued }
        return try .starting(ProposePriceScheduleTool.startDay(text, today: today))
    }

    /// The day given; nil when left out or "now".
    var day: String? {
        if case let .starting(day) = self { day } else { nil }
    }

    /// The day for prices that wait together with `queued` ones.
    func day(after queued: String?) -> String? {
        if case let .starting(day) = self { day } else { queued }
    }

    /// Why the app's or an in-app purchase's price can't start that day:
    /// App Store Connect takes days up to the end of next year.
    func refusal(today: Date) -> String? {
        let last = ManualPriceDays.lastDay(today: today)
        guard let day, day > last else { return nil }
        return String(localized: "App Store Connect takes a day up to \(last). Send an earlier startDate.", comment: "kind:error")
    }
}
