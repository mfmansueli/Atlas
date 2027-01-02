//
//  WorkspaceSectionModels+Pricing.swift
//  Atlas
//

import Foundation

// Pricing's count while another section shows: the kept prices follow
// Review & Push, so the sidebar's number moves when a price is queued or
// taken back (an assistant's, Autopilot's, the person's), not when Pricing
// is opened.
extension WorkspaceSectionModels {
    /// Lays the queue back onto every kept app's prices and counts again.
    /// Not the count while a push runs, nor after it until the prices are
    /// read: the ones it set leave the queue first, and the old ones would
    /// be suggested again.
    func pricingQueueDidChange(summaries: AppSummaryStore, refreshCount: Int, isPushing: Bool) {
        for appID in keptAppIDs {
            guard let kept = keptModels(for: appID), let pricing = kept.pricing else { continue }
            pricing.productsQueueDidChange()
            guard !isPushing, !kept.isBeforeRefresh(.subscriptionPricing, refreshCount: refreshCount), let count = pricing.suggestionCount else { continue }
            summaries.setPricingSuggestionCount(count, for: appID)
        }
    }
}
