//
//  NewInAppPurchaseOfferCode+Validation.swift
//  Atlas
//

import Foundation

extension NewInAppPurchaseOfferCode {
    static var nameLabel: String { String(localized: "offer code name") }

    /// Everything App Store Connect would refuse, in the form's order.
    /// `purchasePrice` is the purchase's US price, when known; `existing`
    /// are its offer codes in App Store Connect, `neighbours` what the app's
    /// other products have: its in-app purchases share the names and the ten
    /// active codes. `takenNames` and `takenCustomCodes` are the app's
    /// waiting in Review & Push.
    func problems(
        purchasePrice: Decimal?,
        existing: [ExistingInAppPurchaseOfferCode],
        neighbours: OfferNeighbours = OfferNeighbours(),
        takenNames: Set<String> = [],
        takenCustomCodes: Set<String> = [],
        today: Date = .now
    ) -> [SubscriptionOfferProblem] {
        var problems: [SubscriptionOfferProblem] = []
        let active = existing.count(where: \.isActive) + neighbours.activeInAppPurchaseCodes
        if active + takenNames.count >= SubscriptionOfferRules.activeInAppPurchaseCodesPerApp {
            problems.append(.tooManyInAppPurchaseOfferCodes(limit: SubscriptionOfferRules.activeInAppPurchaseCodesPerApp))
        }
        problems += SubscriptionOfferRules.nameProblems(name, label: Self.nameLabel)
        let names = takenNames.union(neighbours.inAppPurchaseCodeNames).union(existing.map(\.name))
        if !trimmedName.isEmpty, names.contains(trimmedName) {
            problems.append(.inAppPurchaseOfferCodeNameTaken(trimmedName))
        }
        if eligibilities.isEmpty { problems.append(.noSpenderEligibility) }
        problems += terms.problems(purchasePrice: purchasePrice)
        if let customCode {
            let taken = ExistingInAppPurchaseOfferCode.activeCustomCodes(of: existing).union(neighbours.customCodes).union(takenCustomCodes)
            problems += customCode.problems(taken: taken, today: today)
        }
        if let oneTimeCodes { problems += oneTimeCodes.problems(today: today) }
        return problems
    }

    /// What Apple's Help says no to about its codes, and its API doesn't
    /// document.
    func cautions(today: Date) -> [SubscriptionOfferCaution] {
        (customCode?.cautions(today: today) ?? []) + (oneTimeCodes?.cautions(today: today) ?? [])
    }
}
