//
//  PendingChange+ChangedSections.swift
//  Atlas
//

import Foundation

extension PendingChange {
    /// The sections whose own content this change writes: its section, and
    /// another one when both edit the same thing.
    var changedSections: Set<AppWorkspaceSection> {
        var sections: Set<AppWorkspaceSection> = [section]
        let requests = pushRequests
        // Where the app is sold: Pricing's Availability and App Compliance.
        if requests.contains(where: {
            $0.path.hasPrefix(AppPriceAvailabilityRequests.territoryAvailabilitiesPath) || $0.path == AppPriceAvailabilityRequests.availabilitiesPath
        }) {
            sections.formUnion([.subscriptionPricing, .appInformation])
        }
        // A product's texts are also its state, and a new language is one
        // more for Retention: both show in Pricing.
        let isProductText = section == .storePage && id.hasPrefix("storePage.\(appID).inApp.")
        if isProductText || requests.contains(where: { $0.method == .post && $0.path.hasSuffix("/appInfoLocalizations") }) {
            sections.insert(.subscriptionPricing)
        }
        return sections
    }

    /// What a push of `changes` wrote in `appIDs`, by app, those that
    /// failed included: Apple may have made one all the same.
    static func changedSections(by changes: [PendingChange], in appIDs: Set<StoreApp.ID>) -> [StoreApp.ID: Set<AppWorkspaceSection>] {
        changes.filter { appIDs.contains($0.appID) }.reduce(into: [:]) { changed, change in
            changed[change.appID, default: []].formUnion(change.changedSections)
        }
    }
}
