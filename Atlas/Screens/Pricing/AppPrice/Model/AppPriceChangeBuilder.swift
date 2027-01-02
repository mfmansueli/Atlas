//
//  AppPriceChangeBuilder.swift
//  Atlas
//

import Foundation

/// Turns a price for the app itself into one Review & Push change, shown
/// as "Set up the app’s price" (or "Change the app’s price") with its base
/// country or region, price, start day and proceeds. It's one `POST
/// /v1/appPriceSchedules` (`PriceScheduleOwner`), which replaces the old
/// schedule: today's price stays in it until a later day, and so does
/// every price set by hand in another country or region. Restoring puts
/// back what the base had.
struct AppPriceChangeBuilder {
    let app: StoreApp

    static let idPrefix = "appPrice."

    /// `appPrice.<appID>`: a later price replaces the queued one.
    static func changeID(appID: StoreApp.ID) -> PendingChange.ID {
        "\(idPrefix)\(appID)"
    }

    static func owns(_ change: PendingChange) -> Bool {
        change.id.hasPrefix(idPrefix)
    }

    @MainActor
    static func queued(in queue: ChangeQueue, appID: StoreApp.ID) -> PendingChange? {
        queue.change(id: changeID(appID: appID))
    }

    var group: String { String(localized: "Pricing · App price") }

    /// Whether a price can start on a later day: only in the base country
    /// or region the app has a price in, which is what people pay until
    /// then. One base applies to the whole schedule, so a new one starts
    /// with it.
    static func canSchedule(in territoryID: String, replacing current: AppPriceState) -> Bool {
        current.current.map { $0.baseTerritoryID == territoryID && $0.point != nil } ?? false
    }

    /// A new price in the base country or region, from `startDay` on (nil:
    /// as soon as Apple allows).
    func change(
        point: PricePoint,
        in territory: AppTerritory,
        from startDay: String? = nil,
        replacing current: AppPriceState,
        source: ChangeSource = .you,
        reason: String? = nil,
        evidence: [String] = [],
        at date: Date = .now
    ) -> PendingChange {
        let today = AnalyticsDay(date).iso
        let existing = current.current
        let before = existing?.schedule(today: today)
        let edit = point.appStoreConnectID.map { id in
            var after = before ?? ManualPriceSchedule(baseTerritoryID: territory.id, prices: [], today: today)
            if after.baseTerritoryID != territory.id {
                // The old base follows the new one, as any other country.
                after.useAutomatic(in: after.baseTerritoryID)
                after.baseTerritoryID = territory.id
            }
            after.set(id, in: territory.id, from: startDay)
            return (after: after, change: ManualPriceChange(from: before, to: after, startDay: startDay))
        }
        let kept = existing.map { Self.kept($0, in: territory) } ?? 0
        let text = PriceText(point: point, territory: territory, startDay: startDay, kept: kept)
        let line = Line(
            territory: territory,
            oldValue: existing.map { AppPriceText.price($0.point?.customerPrice ?? 0, in: $0.baseTerritory) } ?? String(localized: "No price"),
            newValue: text.newValue,
            blockedReason: blockedReason(hasPoint: point.appStoreConnectID != nil, after: edit?.after, territory: territory)
        )
        var change = pendingChange(line, write: edit, before: before, source: source, at: date)
        change.creation = PendingCreation(
            id: change.id,
            title: existing == nil ? String(localized: "Set up the app’s price") : String(localized: "Change the app’s price"),
            detail: [detail(text, current: existing), reason].compactMap(\.self).filter { !$0.isEmpty }.joined(separator: " "),
            source: source,
            fields: fields(text, current: existing, source: source, evidence: evidence)
        )
        return change
    }

    /// Takes back what's scheduled in one country or region, so what people
    /// pay there today stays. Nil with nothing scheduled there.
    func keepingToday(
        in territoryID: String, of current: AppCurrentPrice, source: ChangeSource = .you, reason: String? = nil, at date: Date = .now
    ) -> PendingChange? {
        guard let scheduled = current.scheduledText(in: territoryID) else { return nil }
        let before = current.schedule(today: AnalyticsDay(date).iso)
        var after = before
        after.keepToday(in: territoryID)
        let territory = current.scheduled.first { $0.territoryID == territoryID }?.territory ?? AppTerritory(id: territoryID)
        let stays = territoryID == current.baseTerritoryID
            ? String(localized: "Stays \(current.formattedPrice)", comment: "kind:label")
            : String(localized: "Stays as it is today", comment: "kind:label")
        let line = Line(
            territory: territory,
            oldValue: scheduled,
            newValue: String(localized: "\(stays) in \(territory.name)", comment: "kind:value"),
            blockedReason: blockedReason(hasPoint: true, after: after, territory: current.baseTerritory)
        )
        var change = pendingChange(line, write: (after, ManualPriceChange(from: before, to: after)), before: before, source: source, at: date)
        change.creation = PendingCreation(
            id: change.id,
            title: String(localized: "Cancel the app’s scheduled price", comment: "kind:change-title"),
            detail: [String(localized: "What people pay in \(territory.name) today stays.", comment: "kind:description"), reason]
                .compactMap(\.self).joined(separator: " "),
            source: source,
            fields: [PendingChangePart(id: "scheduled.\(territoryID)", title: territory.name, oldValue: scheduled, newValue: stays, source: source)]
        )
        return change
    }

    // MARK: - Private

    private typealias Write = (after: ManualPriceSchedule, change: ManualPriceChange)

    /// What the change reads in Review & Push.
    private struct Line {
        let territory: AppTerritory
        let oldValue: String
        let newValue: String
        let blockedReason: String?
    }

    /// The change with its schedule, and the one that puts the old back.
    private func pendingChange(
        _ line: Line, write: Write?, before: ManualPriceSchedule?, source: ChangeSource, at date: Date
    ) -> PendingChange {
        let owner = PriceScheduleOwner.app(app.id)
        var restore: [PushRequest] = []
        if let before, before.hasContinuousBase, let undo = write?.change.reversed { restore = [owner.request(before, change: undo)] }
        return PendingChange(
            id: Self.changeID(appID: app.id),
            appID: app.id,
            section: .subscriptionPricing,
            group: group,
            title: String(localized: "App price"),
            flagRegion: line.territory.alpha2,
            oldValue: line.oldValue,
            newValue: line.newValue,
            source: source,
            blockedReason: line.blockedReason,
            requests: write.map { [owner.request($0.after, change: $0.change)] } ?? [],
            restoreRequests: restore,
            createdAt: date
        )
    }

    private func blockedReason(hasPoint: Bool, after: ManualPriceSchedule?, territory: AppTerritory) -> String? {
        guard hasPoint, let after else { return String(localized: "No Apple price point for this price. Choose it again in Pricing.") }
        return after.hasContinuousBase ? nil : PriceScheduleStop.noBasePrice(territoryID: territory.id).errorDescription
    }

    /// Other countries and regions that keep a price set by hand.
    private static func kept(_ current: AppCurrentPrice, in territory: AppTerritory) -> Int {
        current.otherManualTerritoryIDs.count { $0 != territory.id }
    }

    private func detail(_ text: PriceText, current: AppCurrentPrice?) -> String {
        var parts: [String] = []
        if let day = text.startDayText {
            let today = current?.formattedPrice ?? ""
            parts.append(String(localized: "Starts on \(day). Until then, it stays \(today).", comment: "kind:description"))
        } else if current != nil {
            parts.append(String(localized: "A new price schedule for \(app.name), starting once Apple processes it."))
        } else {
            parts.append(String(localized: "\(app.name)’s first price, starting once Apple processes it."))
        }
        if let replaced = current.flatMap({ Self.replaced($0, from: text.startDay) }) {
            parts.append(String(localized: "It takes the place of \(replaced).", comment: "kind:hint"))
        }
        if text.kept > 0 {
            parts.append(AppPriceText.kept(text.kept))
        }
        if text.point.customerPrice == 0 {
            if text.kept == 0 { parts.append(String(localized: "Free in every country or region.")) }
        } else {
            parts.append(String(localized: """
            Elsewhere, Apple’s automatic prices apply. A paid price needs an active Paid Applications agreement (App Store Connect → \
            Business).
            """))
        }
        return parts.joined(separator: " ")
    }

    /// What was scheduled in the base for that day or later, which the new
    /// price replaces: "$4.99 from Mar 1".
    static func replaced(_ current: AppCurrentPrice, from startDay: String?) -> String? {
        let gone = current.scheduled.filter { $0.territoryID == current.baseTerritoryID && $0.startDay >= (startDay ?? "") }
        return gone.isEmpty ? nil : gone.map(\.text).joined(separator: ", ")
    }

    private func fields(_ text: PriceText, current: AppCurrentPrice?, source: ChangeSource, evidence: [String]) -> [PendingChangePart] {
        let part = { (id: String, title: String, old: String, new: String) in
            PendingChangePart(id: id, title: title, oldValue: old, newValue: new, source: source)
        }
        let (point, territory) = (text.point, text.territory)
        let oldBase = current.map { AppTerritory.name(of: $0.baseTerritoryID) } ?? ""
        var fields = [
            part("baseTerritory", String(localized: "Base country or region"), oldBase, territory.name),
            part(
                "price", String(localized: "Price"), current?.formattedPrice ?? "",
                AppPriceText.price(point.customerPrice, currencyCode: territory.currencyCode)
            ),
        ]
        if let day = text.startDayText { fields.append(part("startDate", String(localized: "Starts", comment: "kind:label"), "", day)) }
        if point.customerPrice > 0 {
            let old = current?.point.map { CurrencyFormat.forCurrency(current?.currencyCode ?? "USD").format($0.proceeds) } ?? ""
            fields.append(part("proceeds", String(localized: "Proceeds"), old, CurrencyFormat.forCurrency(territory.currencyCode).format(point.proceeds)))
        }
        if !evidence.isEmpty { fields.append(part("evidence", String(localized: "Found in"), "", evidence.joined(separator: "\n"))) }
        return fields
    }

    /// What the change says about the new price.
    private struct PriceText {
        let point: PricePoint
        let territory: AppTerritory
        let startDay: String?
        let kept: Int

        var startDayText: String? { PriceSchedule(startDay: startDay).startDate.map { PricingText.date($0) } }
        var newValue: String { AppPriceText.newPrice(point.customerPrice, in: territory, from: startDay, keeping: kept) }
    }
}
