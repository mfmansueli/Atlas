//
//  SampleSharedStores.swift
//  Atlas
//

/// The stores every window shares, keyed by app: Start Over takes the
/// sample app's part out of each, and its Undo puts it back.
@MainActor
enum SampleSharedStores {
    private static var all: [any AppKeyedStore] {
        [
            NominationsStore.shared, AutoReplyCenter.shared, PriceTestStore.shared, ReviewRiskCenter.shared, CampaignLinkStore.shared,
            WaysToPaySuggestionStore.shared, RejectionStore.shared, GrowPlanStore.shared, ReleaseProposalStore.shared,
            RetentionDraftStore.shared, OverviewPutOffStore.shared, OverviewQuestionDraftStore.shared, OverviewFixedStore.shared,
            EncryptionKeyStore.shared, PromotedAppSupportStore.shared,
        ]
    }

    /// What it returns puts everything back.
    static func clear(_ appID: StoreApp.ID = SampleApps.AppID.lumen) -> @MainActor () -> Void {
        let undos = all.map { $0.takeOut(appID) }
        return { undos.forEach { $0() } }
    }
}
