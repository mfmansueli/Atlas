//
//  WaitingChangesNextUpSource.swift
//  Atlas
//

import Foundation

/// Changes left in Review & Push for a day or more: prices first, with
/// what people pay meanwhile, then the rest as one row. Nothing reaches
/// Apple until the person sends it.
struct WaitingChangesNextUpSource: NextUpSource {
    /// The app's changes in Review & Push.
    var changes: [PendingChange]
    var calendar: Calendar = .current

    func entries(in context: NextUpContext) -> [NextUpEntry] {
        let waiting = changes.filter { $0.awaitingAcceptance == nil && NextUpAge.days(since: $0.createdAt, now: context.now, calendar: calendar) >= 1 }
        let prices = waiting.filter(\.isPriceChange)
        let others = waiting.filter { !$0.isPriceChange }
        return [priceEntry(prices, now: context.now), othersEntry(others, now: context.now)].compactMap(\.self)
    }

    private var reviewTitle: String {
        String(localized: "Review…", comment: "kind:button · an open Overview row, opens Review & Push")
    }

    /// Review & Push is where every change is read once more.
    private var reviewNext: String {
        String(localized: "Review & Push shows it once more before it goes to Apple.", comment: "kind:description · an open Overview row, a change not sent")
    }

    /// Who made them, when it was one assistant.
    private func source(of changes: [PendingChange]) -> OverviewRowSource? {
        let names = Set(changes.map { change -> String? in
            if case let .assistant(name) = change.source { return name }
            return nil
        })
        guard names.count == 1, let name = names.first ?? nil else { return nil }
        return OverviewRowSource(assistant: name)
    }

    // MARK: - Prices

    private func priceEntry(_ prices: [PendingChange], now: Date) -> NextUpEntry? {
        guard let oldest = prices.min(by: { $0.createdAt < $1.createdAt }) else { return nil }
        let age = NextUpAge.text(NextUpAge.days(since: oldest.createdAt, now: now, calendar: calendar))
        let day = ResultReading.dayText(oldest.createdAt)
        let title: String
        let line: String
        let why: String
        if prices.count == 1 {
            let place = Self.place(oldest.flagRegion)
            title = Self.title(isCut: (oldest.deltaPercent ?? 0) < 0, region: oldest.flagRegion, name: place)
            line = source(of: prices) == nil
                ? String(
                    localized: "\(oldest.oldValue) → \(oldest.newValue) · you made it \(age)", comment: "kind:description · an Overview row, a price not sent"
                )
                : String(
                    localized: "\(oldest.oldValue) → \(oldest.newValue) · changed \(age)", comment: "kind:description · an Overview row, a price not sent"
                )
            why = place.map { place in
                String(
                    localized: "You changed the price on \(day), but it was never sent. People in \(place) still pay \(oldest.oldValue).",
                    comment: "kind:why · an open Overview row, a price not sent"
                )
            } ?? String(
                localized: "You changed the price on \(day), but it was never sent. People still pay \(oldest.oldValue).",
                comment: "kind:why · an open Overview row, a price not sent"
            )
        } else {
            title = String(localized: "Send your \(prices.count) price changes", comment: "kind:title · an Overview row, prices not sent")
            line = String(localized: "The first was made \(age)", comment: "kind:description · an Overview row, changes not sent")
            why = String(
                localized: "They wait in Review & Push since \(day). People still pay the old prices.", comment: "kind:why · an open Overview row, prices not sent"
            )
        }
        return NextUpEntry(
            impact: .revenue, date: oldest.createdAt,
            row: OverviewRowContent(
                id: "waiting.prices", tone: .neutral, lead: .symbol("tag"), title: title, line: line,
                detail: OverviewRowContent.Detail(
                    why: why, next: reviewNext, source: source(of: prices), actionTitle: reviewTitle, action: .effect(.reviewPush), canPutOff: true
                )
            ),
            menuDetail: line, isMade: true
        )
    }

    /// "Send your US price cut", "Send your price cut in Germany".
    private static func title(isCut: Bool, region: String?, name: String?) -> String {
        if region == "US" || region == "USA" {
            return isCut
                ? String(localized: "Send your US price cut", comment: "kind:title · an Overview row, a price not sent")
                : String(localized: "Send your new US price", comment: "kind:title · an Overview row, a price not sent")
        }
        guard let name else {
            return isCut
                ? String(localized: "Send your price cut", comment: "kind:title · an Overview row, a price not sent")
                : String(localized: "Send your new price", comment: "kind:title · an Overview row, a price not sent")
        }
        return isCut
            ? String(localized: "Send your price cut in \(name)", comment: "kind:title · an Overview row, a price not sent; a country")
            : String(localized: "Send your new price in \(name)", comment: "kind:title · an Overview row, a price not sent; a country")
    }

    private static func place(_ region: String?) -> String? {
        guard let region else { return nil }
        if region == "US" || region == "USA" { return String(localized: "the US", comment: "kind:other · in a sentence: “People in the US still pay…”") }
        let catalog = TerritoryCatalog.standard
        return catalog.territory(alpha2: region)?.name ?? catalog.territory(code: region)?.name
    }

    // MARK: - The rest

    private func othersEntry(_ others: [PendingChange], now: Date) -> NextUpEntry? {
        guard let oldest = others.min(by: { $0.createdAt < $1.createdAt }) else { return nil }
        let age = NextUpAge.text(NextUpAge.days(since: oldest.createdAt, now: now, calendar: calendar))
        let day = ResultReading.dayText(oldest.createdAt)
        let count = others.count
        let line = count == 1
            ? String(localized: "\(oldest.title) · changed \(age)", comment: "kind:description · an Overview row, a change not sent")
            : String(localized: "The first was made \(age)", comment: "kind:description · an Overview row, changes not sent")
        return NextUpEntry(
            impact: .reach, date: oldest.createdAt,
            row: OverviewRowContent(
                id: "waiting.changes", tone: .neutral, lead: .symbol("arrow.up.circle"),
                title: count == 1
                    ? String(localized: "Send the change you made", comment: "kind:title · an Overview row, a change not sent")
                    : String(localized: "Send the \(count) changes you made", comment: "kind:title · an Overview row, changes not sent"),
                line: line,
                detail: OverviewRowContent.Detail(
                    why: count == 1
                        ? String(
                            localized: "It waits in Review & Push since \(day). Nobody sees it on the App Store yet.",
                            comment: "kind:why · an open Overview row, a change not sent"
                        )
                        : String(
                            localized: "They wait in Review & Push since \(day). Nobody sees them on the App Store yet.",
                            comment: "kind:why · an open Overview row, changes not sent"
                        ),
                    next: reviewNext, source: source(of: others), actionTitle: reviewTitle, action: .effect(.reviewPush), canPutOff: true
                )
            ),
            menuDetail: line, isMade: true
        )
    }
}
