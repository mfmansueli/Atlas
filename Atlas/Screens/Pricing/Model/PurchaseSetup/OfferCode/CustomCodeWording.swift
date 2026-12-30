//
//  CustomCodeWording.swift
//  Atlas
//

import Foundation

/// How Review & Push names a custom code for an offer code App Store
/// Connect has: a new one, or more of one it has (the same code again, with
/// more redemptions or a later last day).
struct CustomCodeWording: Hashable, Sendable {
    let title: String
    let oldValue: String

    init(typed: String, offerName: String, batches: [ExistingCustomCode]) {
        let same = batches.filter { $0.isActive && SubscriptionOfferRules.customCode($0.code) == typed }
        if same.isEmpty {
            title = String(localized: "Offer code “\(offerName)” · custom code")
            oldValue = String(localized: "None")
        } else {
            title = String(localized: "Offer code “\(offerName)” · more of \(typed)", comment: "kind:title · A custom code added again")
            oldValue = same.map(\.summary).joined(separator: "; ")
        }
    }
}
