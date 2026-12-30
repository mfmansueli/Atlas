//
//  WaysToPayReader.swift
//  Atlas
//

import Foundation

/// Reads Ways to Pay from App Store Connect over the push's transport.
struct WaysToPayReader: WaysToPayReading {
    let transport: any PushTransport
    var today: @MainActor () -> Date = { .now }

    // MARK: - What's on

    /// The subscription and its prices have to be read, or nothing here can
    /// be said; its monthly plan and its steps each say when they couldn't.
    func ways(for product: PricingProduct) async throws -> WaysToPay {
        let subscription = try await subscription(product.id)
        let prices: PricingAPIDocument<SubscriptionPriceAttributes> = try await PushPagedRead.document(at: Self.pricesPath(product.id), via: transport)
        let (steps, stepsFailure) = await steps(of: prices, subscriptionID: product.id)
        let day = AnalyticsDay(today()).iso
        let points = prices.includedByKey()
        func priced(_ list: [String: SubscriptionPriceReading.Price]) -> [String: WaysToPayPrice] {
            list.compactMapValues { Self.price($0, points: points, steps: steps) }
        }
        let current = priced(SubscriptionPriceReading.current(prices.data, today: day))
        let (sold, monthly) = await availability(
            of: product.id,
            prices: priced(SubscriptionPriceReading.current(prices.data, plan: .monthly, today: day)),
            scheduled: priced(SubscriptionPriceReading.scheduled(prices.data, plan: .monthly, today: day))
        )
        let market = subscription["marketSettings"] as? [String] ?? []
        let period = subscription["subscriptionPeriod"] as? String
        return WaysToPay(
            subscriptionID: product.id,
            isYearly: period.map { $0 == SubscriptionPeriod.oneYear.rawValue } ?? (product.period == .oneYear),
            isOnAppStore: ["APPROVED", "PENDING_BINARY_APPROVAL"].contains(subscription["state"] as? String ?? product.stateCode ?? ""),
            isFamilySharable: subscription["familySharable"] as? Bool ?? false,
            sellsSeats: subscription["multiSeatStatus"] as? String != "DISABLED",
            sellsToOrganizations: market.contains { $0 != "APP_STORE" },
            territoryIDs: sold ?? Set(current.keys),
            prices: current,
            scheduled: priced(SubscriptionPriceReading.scheduled(prices.data, today: day)),
            monthly: monthly,
            groupsFailure: stepsFailure
        )
    }

    static func subscriptionPath(_ id: String) -> String {
        "/v1/subscriptions/\(id)?fields%5Bsubscriptions%5D=familySharable,multiSeatStatus,marketSettings,state,subscriptionPeriod"
    }

    /// Every price of both plans, with the IDs of its steps.
    static func pricesPath(_ id: String) -> String {
        "/v1/subscriptions/\(id)/prices?include=subscriptionPricePoint,territory,additionalPriceTiers"
            + "&fields%5BsubscriptionPricePoints%5D=customerPrice&fields%5Bterritories%5D=currency"
            + "&fields%5BsubscriptionPriceTiers%5D=minQuantity&limit%5BadditionalPriceTiers%5D=50&limit=200"
    }

    private func subscription(_ id: String) async throws -> [String: Any] {
        let response = try await transport.fetch(Self.subscriptionPath(id))
        let object = try? JSONSerialization.jsonObject(with: response.data) as? [String: Any]
        guard let attributes = (object?["data"] as? [String: Any])?["attributes"] as? [String: Any] else {
            throw AppStoreConnectError.unexpectedPayload
        }
        return attributes
    }

    /// The steps by ID, read only when some price has them.
    private func steps(
        of prices: PricingAPIDocument<SubscriptionPriceAttributes>, subscriptionID: String
    ) async -> (steps: [String: GroupPriceStep], failure: AppleErrorCopy?) {
        let day = AnalyticsDay(today()).iso
        let live = Array(SubscriptionPriceReading.current(prices.data, today: day).values)
            + Array(SubscriptionPriceReading.scheduled(prices.data, today: day).values)
        let tiered = live.filter { !$0.relatedAll("additionalPriceTiers").isEmpty }
        guard !tiered.isEmpty else { return ([:], nil) }
        do {
            let steps = try await SubscriptionPriceTierReader(subscriptionID: subscriptionID).steps(via: transport)
            let isWhole = tiered.allSatisfy { SubscriptionPriceTierReader.steps(of: $0, in: steps) != nil }
            return (steps, isWhole ? nil : AppleErrorCopy(Self.groupsFailure, error: AppStoreConnectError.unexpectedPayload))
        } catch {
            return ([:], AppleErrorCopy(Self.groupsFailure, error: error))
        }
    }

    private static var groupsFailure: String { String(localized: "Group prices didn’t load.", comment: "kind:error") }

    private static func price(
        _ price: SubscriptionPriceReading.Price, points: [PricingAPIIdentifier: PricingAPIIncluded], steps: [String: GroupPriceStep]
    ) -> WaysToPayPrice? {
        guard let point = price.related("subscriptionPricePoint"),
              let amount = points[point]?.attributes?.customerPrice.flatMap(PushPagedRead.decimal)
        else { return nil }
        return WaysToPayPrice(
            id: price.id, price: amount, pricePointID: point.id, startDay: price.attributes.startDate,
            steps: SubscriptionPriceTierReader.steps(of: price, in: steps) ?? []
        )
    }

    /// Where it's sold, and the monthly plan with where it's offered.
    private func availability(
        of subscriptionID: String, prices: [String: WaysToPayPrice], scheduled: [String: WaysToPayPrice]
    ) async -> (sold: Set<String>?, monthly: WaysToPayPart<MonthlyPlan>) {
        do {
            var sold: Set<String>?
            var monthly = MonthlyPlan(prices: prices, scheduled: scheduled)
            for plan in try await SubscriptionAvailabilityReader(subscriptionID: subscriptionID).plans(via: transport, note: { _ in }) {
                let ids = try await PushPagedRead.resources(at: plan.territoriesPath, via: transport) { _ in }.data.compactMap { $0["id"] as? String }
                switch plan.plan {
                case .upfront: sold = Set(ids)
                case .monthly:
                    monthly.availabilityID = plan.id
                    monthly.territoryIDs = Set(ids)
                }
            }
            return (sold, .read(monthly))
        } catch {
            return (nil, .unread(AppleErrorCopy(String(localized: "Monthly payments didn’t load.", comment: "kind:error"), error: error)))
        }
    }
}
