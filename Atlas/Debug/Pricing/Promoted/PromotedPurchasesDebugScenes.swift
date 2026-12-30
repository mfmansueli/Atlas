//
//  PromotedPurchasesDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Pricing → Promoted (board 110), Lumen:
///
/// - `pm-none`, `pm-loading`, `pm-error`: nothing promoted, the first read,
///   a read that failed.
/// - `pm-pick`: Promote a Purchase with Annual and its picture; Family isn't
///   approved.
/// - `pm-added`: Annual added, not pushed.
/// - `pm-order`: a new order waits.
/// - `pm-ready`, `pm-review`, `pm-reject`: the picture is ready to submit, in
///   review, rejected.
/// - `pm-live`, `pm-edit`, `pm-stop-sheet`, `pm-stop`: on the App Store,
///   Edit…, Stop Promoting…, and a purchase that leaves with the push.
/// - `pm-code`, `pm-build`, `pm-ask`: the app has no code for them, the code
///   waits for a build, nobody knows.
/// - `pm-full`: Apple's 20.
/// - `pm-making`, `pm-choose`, `pm-made`, `pm-nothing`: Make the Picture…
///   while it runs, its pictures in the sheet and on the page, none came.
/// - `pm-suggest`: an assistant proposes one to add and one to stop.
/// - `pm-rp`, `pm-rpo`: Review & Push with a purchase, and with a new order.
/// - `pm-contrast`: the note, a row and the preview with Increase Contrast.
enum PromotedPurchasesDebugScenes {
    private typealias Data = PromotedPurchasesSampleData

    static let ids = [
        "pm-none", "pm-loading", "pm-error", "pm-pick", "pm-added", "pm-order", "pm-ready", "pm-review", "pm-reject", "pm-live", "pm-edit",
        "pm-stop-sheet", "pm-stop", "pm-code", "pm-build", "pm-ask", "pm-full", "pm-making", "pm-choose", "pm-made", "pm-nothing", "pm-suggest",
        "pm-rp", "pm-rpo", "pm-contrast",
    ]

    @MainActor
    static func view(for id: String) -> AnyView? {
        guard ids.contains(id) else { return nil }
        if id == "pm-contrast" { return AnyView(PromotedContrastDebugScene(services: promoted(for: "pm-code"))) }
        var services = WorkspaceServices.debug
        services.promotedPurchases = promoted(for: id)
        services.pricing = SamplePricingServices(
            launch: PricingDebugLaunch(showsProducts: true, pricingPage: .promoted), extraProducts: id == "pm-full" ? Data.themes : [Data.family]
        )
        return AnyView(DebugMainScene(
            services: services, section: .subscriptionPricing, pendingChanges: changes(for: id),
            presentedSheet: ["pm-rp", "pm-rpo"].contains(id) ? .review : nil
        ))
    }

    // MARK: - What App Store Connect has

    @MainActor
    private static func promoted(for id: String) -> SamplePromotedPurchasesServices {
        SamplePromotedPurchasesServices(
            lumen: content(for: id), error: id == "pm-error" ? .server(statusCode: 503, detail: nil) : nil,
            delay: id == "pm-loading" ? .seconds(3600) : nil, launch: launch(for: id)
        )
    }

    @MainActor
    private static func content(for id: String) -> PromotedPurchasesContent {
        switch id {
        case "pm-order", "pm-rpo": Data.live([Data.lifetime, Data.annual, Data.monthly])
        case "pm-ready": Data.content(Data.annual, review: .prepareForSubmission, state: "PREPARE_FOR_SUBMISSION")
        case "pm-review": Data.content(Data.annual, review: .inReview, state: "IN_REVIEW")
        case "pm-reject": Data.content(Data.annual, review: .rejected, state: "REJECTED")
        case "pm-live", "pm-edit", "pm-stop", "pm-stop-sheet", "pm-build", "pm-ask", "pm-suggest": Data.live([Data.annual, Data.lifetime])
        case "pm-code": Data.live([Data.annual])
        case "pm-full": Data.full
        default: PromotedPurchasesContent()
        }
    }

    // MARK: - What waits in Review & Push

    @MainActor
    private static func changes(for id: String) -> [PendingChange] {
        switch id {
        case "pm-added", "pm-rp":
            [Data.add(Data.annual, picture: Data.annualFile)]
        case "pm-order", "pm-rpo":
            [Data.order([Data.annual, Data.lifetime, Data.monthly], before: [Data.lifetime, Data.annual, Data.monthly])]
        case "pm-stop":
            [Data.stop(Data.lifetime)]
        case "pm-suggest":
            suggestions
        default:
            []
        }
    }

    @MainActor
    private static var suggestions: [PendingChange] {
        let source = ChangeSource.assistant(client: "Claude Code")
        return [
            PromotedPurchaseChangeBuilder.proposed(
                PromotedPurchaseChangeBuilder.add(Data.purchase(Data.monthly), picture: Data.nightFile, appID: Data.appID, source: source),
                why: "61% of new subscribers start with Monthly.",
                layers: SuggestionLayers(details: "Of 412 first subscriptions in the last 28 days, 251 were Monthly.", confidence: .fairlySure)
            ),
            PromotedPurchaseChangeBuilder.proposed(
                PromotedPurchaseChangeBuilder.stop(
                    Data.purchase(Data.lifetime), promotionID: "promotion.\(Data.lifetime.id)", appName: "Lumen", appID: Data.appID, source: source
                ),
                why: "Nobody bought it from the App Store in 90 days.", layers: SuggestionLayers(confidence: .notVerySure)
            ),
        ]
    }

    // MARK: - What the page opens with

    @MainActor
    private static func launch(for id: String) -> PromotedPurchasesDebugLaunch {
        var launch = PromotedPurchasesDebugLaunch(answer: id == "pm-code" ? .notYet : id == "pm-ask" ? nil : .canFinish, waitsForBuild: id == "pm-build")
        switch id {
        case "pm-pick":
            launch.sheet = .promote(Data.annual)
            launch.chosenPicture = (SamplePromotedPicture.annual.png, "annual.png")
        case "pm-edit": launch.sheet = .edit(Data.annual)
        case "pm-stop-sheet": launch.sheet = .stop(Data.lifetime)
        case "pm-making":
            launch.sheet = .promote(Data.annual)
            launch.runs = [Data.run(.making, pictures: 1)]
        case "pm-choose":
            launch.sheet = .promote(Data.annual)
            launch.runs = [Data.run(.ready, pictures: 3)]
        case "pm-made": launch.runs = [Data.run(.ready, pictures: 3)]
        case "pm-nothing": launch.runs = [Data.run(.failed, pictures: 0)]
        default: break
        }
        return launch
    }
}
#endif
