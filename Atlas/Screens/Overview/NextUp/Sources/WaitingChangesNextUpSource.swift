//
//  WaitingChangesNextUpSource.swift
//  Atlas
//

import Foundation

/// Changes left in Review & Push for a day or more (board 97): prices
/// first, with the money at stake (“US price −60% waiting 6 days”), then
/// the rest as one item. Nothing goes live until it's pushed.
struct WaitingChangesNextUpSource: NextUpSource {
    /// The app's changes in Review & Push.
    var changes: [PendingChange]
    var calendar: Calendar = .current

    func entries(in context: NextUpContext) -> [NextUpEntry] {
        let waiting = changes.filter { $0.awaitingAcceptance == nil && days(since: $0.createdAt, now: context.now) >= 1 }
        let prices = waiting.filter(\.isPriceChange)
        let others = waiting.filter { !$0.isPriceChange }
        var entries: [NextUpEntry] = []
        if let entry = priceEntry(prices, now: context.now) { entries.append(entry) }
        if let entry = othersEntry(others, now: context.now) { entries.append(entry) }
        return entries
    }

    private func days(since date: Date, now: Date) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: date), to: calendar.startOfDay(for: now)).day ?? 0
    }

    private var review: NextUpAction {
        NextUpAction(title: String(localized: "Review…", comment: "kind:button · Next up, opens Review & Push"), style: .tinted, effect: .reviewPush)
    }

    private var notPushed: NextUpEntry.Pill {
        NextUpEntry.Pill(text: String(localized: "Not pushed", comment: "kind:pill · Next up, a change waiting in Review & Push"), style: .accent)
    }

    /// One price: its country, the cut or rise and how long; several: how
    /// many countries.
    private func priceEntry(_ prices: [PendingChange], now: Date) -> NextUpEntry? {
        guard let oldest = prices.min(by: { $0.createdAt < $1.createdAt }) else { return nil }
        let days = days(since: oldest.createdAt, now: now)
        let since = oldest.createdAt.formatted(.dateTime.month(.abbreviated).day())
        let title: String
        let why: String
        if prices.count == 1 {
            let delta = oldest.deltaPercent.map(Self.percent) ?? ""
            title = String(localized: "\(oldest.flagRegion ?? oldest.title) price \(delta) waiting \(Self.daysText(days))", comment: "kind:title · Next up, a price change not pushed")
            why = String(
                localized: "\(oldest.oldValue) → \(oldest.newValue) has been in Review & Push since \(since).",
                comment: "kind:description · Next up, a price change not pushed"
            )
        } else {
            title = String(
                localized: "Prices in \(prices.count) countries waiting \(Self.daysText(days))", comment: "kind:title · Next up, price changes not pushed"
            )
            why = String(
                localized: "\(prices.count) price changes have been in Review & Push since \(since).",
                comment: "kind:description · Next up, price changes not pushed"
            )
        }
        return NextUpEntry(
            id: "waiting.prices", impact: .revenue, date: oldest.createdAt, tone: .accent, systemImage: "tag",
            title: title, why: why, pills: [notPushed], action: review,
            menuDetail: String(localized: "In Review & Push · \(review.title)", comment: "kind:description · menu bar, Next up line")
        )
    }

    private func othersEntry(_ others: [PendingChange], now: Date) -> NextUpEntry? {
        guard let oldest = others.min(by: { $0.createdAt < $1.createdAt }) else { return nil }
        let days = days(since: oldest.createdAt, now: now)
        let since = oldest.createdAt.formatted(.dateTime.month(.abbreviated).day())
        let title = others.count == 1
            ? String(localized: "1 change waiting \(Self.daysText(days))", comment: "kind:title · Next up, changes not pushed")
            : String(localized: "\(others.count) changes waiting \(Self.daysText(days))", comment: "kind:title · Next up, changes not pushed")
        return NextUpEntry(
            id: "waiting.changes", impact: .reach, date: oldest.createdAt, tone: .accent, systemImage: "arrow.up.circle",
            title: title,
            why: String(
                localized: "In Review & Push since \(since); nothing goes live until you push.", comment: "kind:description · Next up, changes not pushed"
            ),
            pills: [notPushed], action: review,
            menuDetail: String(localized: "In Review & Push · \(review.title)", comment: "kind:description · menu bar, Next up line")
        )
    }

    /// "1 day", "6 days".
    static func daysText(_ days: Int) -> String {
        days == 1 ? String(localized: "1 day", comment: "kind:other · Next up, how long") : String(localized: "\(days) days", comment: "kind:other · Next up, how long")
    }

    /// "−60%", "+20%".
    static func percent(_ value: Int) -> String {
        value < 0 ? "−\(-value)%" : "+\(value)%"
    }
}
