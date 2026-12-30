//
//  GroupPriceFiller.swift
//  Atlas
//

import Foundation

/// Every country's steps from the ones set in one of them. Apple's answer
/// counts where the country has Apple's own price; where the price was set
/// apart, the steps are as much cheaper than it, on Apple's points.
struct GroupPriceFiller {
    /// The country the person set the steps in.
    var territoryID: String
    var steps: [GroupPriceStep]
    var prices: [String: WaysToPayPrice]
    var equalized: [String: EqualizedGroupPrice]
    var ladders: [String: PricePointLadder]

    /// The steps by country. One with no room under its price for as many
    /// steps isn't in it: its price stays as it is.
    func countries() -> [String: [GroupPriceStep]] {
        var result = [territoryID: steps]
        for (id, price) in prices where id != territoryID {
            if let filled = apple(price, in: id) ?? relative(price, in: id) { result[id] = filled }
        }
        return result
    }

    private func apple(_ price: WaysToPayPrice, in id: String) -> [GroupPriceStep]? {
        guard let answer = equalized[id], answer.firstPointID == price.pricePointID, let ladder = ladders[id] else { return nil }
        var filled: [GroupPriceStep] = []
        for step in steps {
            guard let pointID = answer.points[step.fromSeats], let point = ladder.points.first(where: { $0.appStoreConnectID == pointID }),
                  point.customerPrice < filled.last?.price ?? price.price
            else { return nil }
            filled.append(GroupPriceStep(fromSeats: step.fromSeats, price: point.customerPrice, pricePointID: pointID))
        }
        return filled
    }

    private func relative(_ price: WaysToPayPrice, in id: String) -> [GroupPriceStep]? {
        guard let ladder = ladders[id], let first = prices[territoryID]?.price, first > 0 else { return nil }
        var filled: [GroupPriceStep] = []
        for step in steps {
            let ceiling = filled.last?.price ?? price.price
            let below = PricePointLadder(
                territoryID: id, currencyCode: ladder.currencyCode, points: ladder.points.filter { $0.customerPrice < ceiling && $0.customerPrice > 0 }
            )
            guard let point = below.nearest(to: price.price * step.price / first, rounding: .auto), let pointID = point.appStoreConnectID else { return nil }
            filled.append(GroupPriceStep(fromSeats: step.fromSeats, price: point.customerPrice, pricePointID: pointID))
        }
        return filled
    }
}
