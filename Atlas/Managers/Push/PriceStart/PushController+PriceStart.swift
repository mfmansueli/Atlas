//
//  PushController+PriceStart.swift
//  Atlas
//

import Foundation

/// How a subscription's price goes in. Apple takes one scheduled price per
/// territory, wants a start day once the subscription is approved, and
/// deletes a price only before it starts. So a price that takes the place of
/// a scheduled one deletes it first and puts it back when Apple refuses the
/// new one; and one without a day goes with the first day Apple takes.
extension PushController {
    /// Sends one request; a subscription price by the rules above.
    func sendDating(_ request: PushRequest, at index: Int, transport: any PushTransport) async throws -> AppStoreConnectResponse {
        if let removal = ScheduledPriceRemoval(request) { return try await send(removal, at: index, transport: transport) }
        guard let price = SubscriptionPriceCreateRequest(request) else { return try await transport.send(request) }
        // A price test queued by an earlier Atlas carries its way back, which
        // Apple refuses while the test price is scheduled. Pricing offers it
        // once the test has started.
        if PriceTestReturnDay.isPlaceholder(price) { return Self.nothingSent }
        return try await send(price, at: index, transport: transport)
    }

    /// The change as it ended: the day each of its prices starts, and an undo
    /// that takes away what was scheduled instead of adding to it.
    func settlePrices(at index: Int) {
        let made = items[index].madePrices
        guard !made.isEmpty else { return }
        update(index) { $0.change = SubscriptionPriceOutcome(made: made).applied(to: $0.change) }
    }

    /// Whether what a price change starts from is still so, before it goes;
    /// nil when `check` isn't about a subscription's price.
    func remoteValue(of check: ConflictCheck, at index: Int, transport: any PushTransport) async throws -> String? {
        if let ways = WaysToPayCheck(items[index].change) {
            try await ways.run(putBack: items[index].putBackPriceIDs, today: now(), via: transport) { noteRequest($0) }
            return check.expected
        }
        guard let price = SubscriptionPriceCheck(check) else {
            do {
                let response = try await transport.fetch(check.path)
                noteRequest(response.rateLimit)
                return check.value(in: response.data)
            } catch AppStoreConnectError.notFound where check.missingIsEmpty == true {
                return nil
            }
        }
        let response = try await transport.fetch(price.path)
        noteRequest(response.rateLimit)
        // One an earlier try put back is there under another ID.
        let putBack = items[index].putBackPriceIDs[price.territoryID]
        if let stop = price.stop(items[index].change, putBack: putBack, in: response.data, today: now()) { throw stop }
        return price.currentPrice(in: response.data, today: now())
    }

    private static let nothingSent = AppStoreConnectResponse(data: Data(), rateLimit: nil)

    // MARK: - Taking away

    /// Deletes a price that hasn't started. One that has, by its day or by
    /// Apple's refusal, stays, and what replaces it then goes instead.
    private func send(_ removal: ScheduledPriceRemoval, at index: Int, transport: any PushTransport) async throws -> AppStoreConnectResponse {
        guard !removal.price.hasStarted(on: now()) else {
            guard removal.staysOnceStarted != true else { return Self.nothingSent }
            guard let instead = removal.whenStarted else { throw ScheduledPriceError.hasStarted(removal.price) }
            return try await send(instead, at: index, transport: transport)
        }
        do {
            return try await transport.send(removal.price.deletion)
        } catch AppStoreConnectError.notFound {
            // Gone already: an earlier try, or App Store Connect.
            return Self.nothingSent
        } catch let refusal as AppStoreConnectError where Self.isRejection(refusal) {
            guard removal.staysOnceStarted != true else { return Self.nothingSent }
            guard let instead = removal.whenStarted else { throw refusal }
            return try await send(instead, at: index, transport: transport)
        }
    }

    /// Deletes the scheduled price a new one takes the place of, unless it
    /// has started: then there's nothing to make room for.
    private func takeAway(_ price: ScheduledSubscriptionPrice, at index: Int, transport: any PushTransport) async throws {
        guard !items[index].takenPrices.contains(price.territoryID), !price.hasStarted(on: now()) else { return }
        var current = price
        current.id = items[index].putBackPriceIDs[price.territoryID] ?? price.id
        do {
            let response = try await transport.send(current.deletion)
            noteRequest(response.rateLimit)
            update(index) { $0.takenPrices.insert(price.territoryID) }
        } catch AppStoreConnectError.notFound {
            // Gone already.
        }
    }

    /// Schedules the price again as it was.
    private func putBack(_ price: ScheduledSubscriptionPrice, at index: Int, transport: any PushTransport) async throws {
        let response = try await sendPlan(price.create(), transport: transport)
        noteRequest(response.rateLimit)
        let made = ScheduledSubscriptionPrice(madeFrom: price.create(), answer: response.data)
        update(index) { item in
            item.takenPrices.remove(price.territoryID)
            item.putBackPriceIDs[price.territoryID] = made?.id
        }
    }

    // MARK: - Setting

    private func send(_ price: SubscriptionPriceCreateRequest, at index: Int, transport: any PushTransport) async throws -> AppStoreConnectResponse {
        var create = price
        if price.atlas?.startsSoonestOncePassed == true, let day = price.startDay, day <= AnalyticsDay(now()).iso {
            create = create.starting(on: nil)
        }
        guard let replaced = price.atlas?.replaces else { return try await sendDated(create, at: index, transport: transport) }
        try await takeAway(replaced, at: index, transport: transport)
        do {
            return try await sendDated(create, at: index, transport: transport)
        } catch let refusal {
            guard items[index].takenPrices.contains(replaced.territoryID) else { throw refusal }
            do {
                try await putBack(replaced, at: index, transport: transport)
            } catch {
                // Without an answer Apple may have made the new one: then
                // there's no room for the old one, and nothing is lost.
                guard Self.isRejection(refusal) || !Self.isRejection(error) else { throw refusal }
                let apple = (refusal as? AppStoreConnectError)?.pushFailureText ?? Self.failureText(refusal)
                throw ScheduledPriceError.notPutBack(replaced, refusal: apple)
            }
            throw refusal
        }
    }

    private static func isRejection(_ error: any Error) -> Bool {
        (error as? AppStoreConnectError)?.isRejected ?? false
    }

    /// Without a day Apple reads it as the subscription's first price: once
    /// the subscription is approved it goes again with tomorrow, then with
    /// the day Apple names.
    private func sendDated(_ price: SubscriptionPriceCreateRequest, at index: Int, transport: any PushTransport) async throws -> AppStoreConnectResponse {
        guard price.startDay == nil else { return try await sendNoting(price, at: index, transport: transport) }
        for _ in 0..<2 {
            let day = priceStarts.day(for: price)
            do {
                return try await sendNoting(price.starting(on: day), findsDay: true, at: index, transport: transport)
            } catch let refusal as AppStoreConnectError {
                guard let next = PriceStartDays.next(after: refusal, tried: day, today: now()) else { throw refusal }
                priceStarts.use(next, for: price)
            }
        }
        let day = priceStarts.day(for: price)
        return try await sendNoting(price.starting(on: day), findsDay: true, at: index, transport: transport)
    }

    /// Keeps what Apple scheduled, for Activity and the undo.
    private func sendNoting(
        _ price: SubscriptionPriceCreateRequest, findsDay: Bool = false, at index: Int, transport: any PushTransport
    ) async throws -> AppStoreConnectResponse {
        let response = try await sendPlan(price, transport: transport)
        if let made = ScheduledSubscriptionPrice(madeFrom: price, answer: response.data) {
            update(index) { $0.madePrices[price.territoryID] = made }
        }
        if findsDay, let day = price.startDay { priceStarts.noteAccepted(day) }
        return response
    }

    /// Says it's the price paid all at once, unless Apple refuses that word.
    /// A monthly price always says so: without it Apple would take it for
    /// the year's.
    private func sendPlan(_ price: SubscriptionPriceCreateRequest, transport: any PushTransport) async throws -> AppStoreConnectResponse {
        var create = price.asSent
        guard price.plan == .upfront else { return try await transport.send(create.request) }
        // This price's own: several go at once, and the first one refused
        // stops the naming for all of them.
        let namesPlan = priceStarts.namesPlan
        create.data.attributes.planType = namesPlan ? .upfront : nil
        do {
            return try await transport.send(create.request)
        } catch let refusal as AppStoreConnectError where namesPlan && refusal.isPlanTypeRefusal {
            priceStarts.stopNamingPlan()
            create.data.attributes.planType = nil
            return try await transport.send(create.request)
        }
    }
}
