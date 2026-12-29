//
//  PushController+PriceStart.swift
//  Atlas
//

import Foundation

extension PushController {
    /// Sends one request. A price change without a start day that Apple
    /// wants dated (its subscription is approved) goes again with the
    /// first day Apple takes, and the change says so from then on.
    func sendDating(_ request: PushRequest, at index: Int, transport: any PushTransport) async throws -> AppStoreConnectResponse {
        guard let price = UndatedPriceChange(request) else { return try await transport.send(request) }
        let startsTest = PriceTestChanges.reading(items[index].change.id)?.kind == .start
        // Without a day, with tomorrow, and with the day Apple names.
        for _ in 0..<2 {
            let day = priceStarts.day(for: price.subscriptionID)
            if day != nil, startsTest { throw PriceTestNeedsTwoDates() }
            do {
                return try await send(price, or: request, on: day, at: index, transport: transport)
            } catch let refusal as AppStoreConnectError {
                guard let next = PriceStartDays.next(after: refusal, tried: day, today: now()) else { throw refusal }
                priceStarts.use(next, for: price.subscriptionID)
            }
        }
        return try await send(price, or: request, on: priceStarts.day(for: price.subscriptionID), at: index, transport: transport)
    }

    private func send(
        _ price: UndatedPriceChange, or request: PushRequest, on day: String?, at index: Int, transport: any PushTransport
    ) async throws -> AppStoreConnectResponse {
        guard let day else { return try await transport.send(request) }
        let response = try await transport.send(price.starting(on: day))
        priceStarts.noteAccepted(day)
        // Its only request, so nothing of it is left to line up on a retry:
        // Activity and Pricing's history get the day it starts.
        let change = items[index].change
        if change.pushRequests == [request], !PriceTestChanges.owns(change) {
            let schedule = PriceSchedule(startDay: day, preservesCurrentPrice: price.preservesCurrentPrice)
            update(index) { $0.change = schedule.applied(to: $0.change) }
        }
        return response
    }
}
