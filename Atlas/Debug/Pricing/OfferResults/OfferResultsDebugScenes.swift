//
//  OfferResultsDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Board 101's states of Pricing → Results on Lumen Journal
/// (`DebugOfferResults`), the canvas's `g*` names resolving here through
/// `DesignSceneAliases`:
///
/// - `pr-trials` (`g`): the free week with 0 of 24 downloads, a bound and
///   Too few, about how long to Fairly sure, and a US price waiting.
/// - `pr-trials-big` (`g-big`): the 3-day trial that got worse where it
///   matters, and a price change too early to tell.
/// - `pr-trials-empty` (`g-empty`): no offer to read yet.
/// - `pr-trials-load` (`g-load`): Apple's reports still being read.
/// - `pr-trials-err` (`g-err`): a key that can't read sales.
/// - `pr-trials-fail`: the read failed (offline).
enum OfferResultsDebugScenes {
    static let ids = ["pr-trials", "pr-trials-big", "pr-trials-empty", "pr-trials-load", "pr-trials-err", "pr-trials-fail"]

    @MainActor
    static func view(for id: String) -> AnyView? {
        switch id {
        case "pr-trials":
            scene(.small, queued: [DebugOfferResults.queuedUSPrice])
        case "pr-trials-big":
            scene(.big)
        case "pr-trials-empty":
            scene(.noOffer)
        case "pr-trials-load":
            scene(.small) { $0.offerInputDelay = .seconds(3600) }
        case "pr-trials-err":
            scene(.small, salesState: .keyCannotRead)
        case "pr-trials-fail":
            scene(.small) { $0.offerInputError = .server(statusCode: 503, detail: nil) }
        default:
            nil
        }
    }

    @MainActor
    private static func scene(
        _ sample: DebugOfferResults.Sample,
        salesState: SalesState = .ready,
        queued: [PendingChange] = [],
        configure: (inout SamplePricingServices) -> Void = { _ in }
    ) -> AnyView {
        var workspace = WorkspaceServices.debug
        var pricing = SamplePricingServices()
        pricing.offerInput = DebugOfferResults.input(sample, salesState: salesState)
        pricing.launch = PricingDebugLaunch(showsProducts: true, today: DebugOfferResults.today, pricingPage: .results)
        configure(&pricing)
        workspace.pricing = pricing
        return AnyView(DebugMainScene(
            services: workspace, selectedAppID: DebugFixtures.AppID.lumen, section: .subscriptionPricing,
            pendingChanges: queued, pushRecords: DebugOfferResults.records(sample), pricingModes: DebugWorkspace.pricingModes
        ))
    }
}
#endif
