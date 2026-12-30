//
//  ReviewPushDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Review & Push and Activity DEBUG scenes (`-AtlasDebugScene <id>`),
/// as the design's "Review & Push" board shows them.
enum ReviewPushDebugScenes {
    static let ids = [
        "review", "review-slow", "review-six", "review-empty", "review-assistant", "review-newversion", "review-inapp-note", "review-livetext",
        "push-progress", "push-done", "push-partial", "push-conflict", "push-version-refused", "push-steps", "push-steps-refused",
        "push-steps-many", "push-price-start", "activity", "banner-offline", "banner-rate", "banner-api",
        "review-draft", "review-draft-refused",
    ]

    @MainActor
    static func view(for id: String) -> AnyView? {
        reviewScene(id) ?? versionScene(id) ?? draftScene(id) ?? bannerScene(id)
    }

    /// Things in a draft submission: each group says so and offers to take
    /// it out, and App Store Connect refusing that.
    @MainActor
    private static func draftScene(_ id: String) -> AnyView? {
        switch id {
        case "review-draft": scene(DebugReviewData.draftChanges, sheet: .review, transport: DebugReviewData.draftTransport)
        case "review-draft-refused": scene(DebugReviewData.draftChanges, sheet: .review, transport: DebugReviewData.refusedDraftTransport)
        default: nil
        }
    }

    /// The next version (board 106), which App Store Connect doesn't have:
    /// with its texts, beside the App Store version's Promotional Text, and
    /// App Store Connect refusing to create it, so its texts wait.
    @MainActor
    private static func versionScene(_ id: String) -> AnyView? {
        switch id {
        case "review-newversion":
            scene(DebugReviewData.newVersionChanges, sheet: .review, hasNextVersion: false)
        case "review-livetext":
            scene([DebugReviewData.livePromotionalText] + DebugReviewData.newVersionChanges, sheet: .review, hasNextVersion: false)
        case "push-version-refused":
            scene(
                DebugReviewData.newVersionChanges,
                sheet: .review,
                transport: DebugPushTransport(delay: .milliseconds(20), failures: ["/v1/appStoreVersions": DebugReviewData.versionRefusal]),
                autoPush: true,
                hasNextVersion: false
            )
        default:
            nil
        }
    }

    @MainActor
    private static func reviewScene(_ id: String) -> AnyView? {
        switch id {
        case "review":
            scene(DebugReviewData.reviewChanges, sheet: .review)
        case "review-slow":
            // Slow enough to minimize the push while it runs.
            scene(DebugReviewData.reviewChanges, sheet: .review, transport: DebugPushTransport(delay: .milliseconds(1500)))
        case "review-six":
            scene(DebugReviewData.sixChanges, sheet: .review)
        case "review-empty":
            scene([], sheet: .review)
        case "review-assistant":
            scene(DebugReviewData.assistantChanges, sheet: .review)
        case "review-inapp-note":
            scene(DebugReviewData.reviewNoteChanges, sheet: .review)
        case "push-progress":
            scene(DebugReviewData.annualPriceChanges, sheet: .review, transport: DebugPushTransport(delay: .milliseconds(900)), autoPush: true)
        case "push-done":
            scene(DebugReviewData.sixChanges, sheet: .review, transport: DebugPushTransport(delay: .milliseconds(20)), autoPush: true)
        case "push-partial":
            scene(
                DebugReviewData.annualPriceChanges,
                sheet: .review,
                transport: DebugPushTransport(delay: .milliseconds(20), failures: DebugReviewData.partialFailures),
                autoPush: true
            )
        // A new subscription alone, its steps open as they go.
        case "push-steps":
            scene([DebugReviewData.newSubscriptionWithTrial], sheet: .review, transport: DebugStepsPushTransport(delay: .milliseconds(900)), autoPush: true)
        // A free trial refused in two countries: alone, its countries open,
        // and beside other changes.
        case "push-steps-refused":
            scene(
                [DebugReviewData.trialEverywhere],
                sheet: .review,
                transport: DebugStepsPushTransport(delay: .milliseconds(30), refusesBatches: true, refused: ["BRA", "IND"]),
                autoPush: true
            )
        case "push-steps-many":
            scene(
                [DebugReviewData.trialEverywhere, DebugReviewData.newSubscriptionWithTrial] + DebugReviewData.annualPriceChanges.prefix(4),
                sheet: .review,
                transport: DebugStepsPushTransport(delay: .milliseconds(30), refusesBatches: true, refused: ["BRA", "IND"]),
                autoPush: true
            )
        // Prices of an approved subscription: Apple wants a start day.
        case "push-price-start":
            scene(
                DebugReviewData.annualPriceChanges,
                sheet: .review,
                transport: DebugStepsPushTransport(delay: .milliseconds(300), isApproved: true),
                autoPush: true
            )
        case "push-conflict":
            scene(DebugReviewData.conflictChanges, sheet: .review)
        case "activity":
            scene([], sheet: .activity)
        default:
            nil
        }
    }

    @MainActor
    private static func bannerScene(_ id: String) -> AnyView? {
        switch id {
        case "banner-offline":
            scene(DebugReviewData.annualPriceChanges, notice: .offline)
        case "banner-rate":
            scene(DebugReviewData.annualPriceChanges, notice: .rateLimited)
        case "banner-rate-read":
            scene([], notice: .readsRateLimited)
        case "banner-api":
            scene(
                DebugReviewData.annualPriceChanges,
                notice: .apiError(PushController.refusalText(.rejected(
                    statusCode: 409,
                    code: "ENTITY_ERROR.ATTRIBUTE.INVALID",
                    detail: "An attribute value is not acceptable for the current resource."
                )))
            )
        default:
            nil
        }
    }

    @MainActor
    private static func scene(
        _ changes: [PendingChange],
        sheet: WorkspaceSheet? = nil,
        transport: any PushTransport = DebugPushTransport(),
        autoPush: Bool = false,
        notice: PushNotice? = nil,
        hasNextVersion: Bool = true
    ) -> AnyView {
        var services = WorkspaceServices.debug
        services.push = transport
        if !hasNextVersion { services.storePage = SampleStorePageServices(hasEditableVersion: false) }
        return AnyView(DebugMainScene(
            services: services,
            pendingChanges: changes,
            pushRecords: DebugReviewData.activityRecords,
            presentedSheet: sheet,
            autoPush: autoPush,
            notice: notice
        ))
    }
}
#endif
