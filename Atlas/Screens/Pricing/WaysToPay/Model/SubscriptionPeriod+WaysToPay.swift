//
//  SubscriptionPeriod+WaysToPay.swift
//  Atlas
//

import Foundation

/// What a price is for, after the amount: "$39.99 a year".
extension SubscriptionPeriod {
    var priceSuffix: String {
        switch self {
        case .oneWeek: String(localized: "a week", comment: "kind:label · after a price")
        case .oneMonth: String(localized: "a month", comment: "kind:label · after a price")
        case .twoMonths: String(localized: "every 2 months", comment: "kind:label · after a price")
        case .threeMonths: String(localized: "every 3 months", comment: "kind:label · after a price")
        case .sixMonths: String(localized: "every 6 months", comment: "kind:label · after a price")
        case .oneYear: String(localized: "a year", comment: "kind:label · after a price")
        }
    }

    /// The column of a seat's price: "Each seat, a year".
    var eachSeatTitle: String {
        String(localized: "Each seat, \(priceSuffix)", comment: "kind:column · the value reads “a year”")
    }
}
