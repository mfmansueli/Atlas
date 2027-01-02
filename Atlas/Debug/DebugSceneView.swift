//
//  DebugSceneView.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Renders a `DebugScene` id with canned services:
///
/// - `apps`, `apps-empty`, `apps-error`, `lib-loading`: the main window with
///   the sample apps (Lumen Journal selected), none, a failed load, or the
///   first sync still running.
/// - `tb-text`: the toolbar's title and a button's texts changing after
///   it measured them (`ToolbarTextChangeDebugScene`).
/// - `apps-unnamed`: the sample apps under a key the person hasn't named;
///   App Store Connect calls its team Northpier Studio.
/// - `overview`: Lumen Journal's overview.
///
/// Ids it doesn't know go to each area's own list (`ConnectDebugScenes`, `SetupDebugScenes`, `AppleTextsDebugScenes`,
/// `SettingsDebugScenes`, `ReviewPushDebugScenes`, `ReviewPushPillDebugScenes`, `PricingDebugScenes`, `PricesByCountryDebugScenes`, `PricingConfidenceDebugScenes`, `PricingDecisionsDebugScenes`, `OfferResultsDebugScenes`,
/// `PricingMCPDebugScenes`, `AppPriceDebugScenes`,
/// `RetentionDebugScenes`, `PromotedPurchasesDebugScenes`, `StorePageDebugScenes`, `StoreVersionDebugScenes`, `SentVersionDebugScenes`, `KeywordsDebugScenes`, `IdeasDebugScenes`, `StorePreviewDebugScenes`, `AppInformationDebugScenes`,
/// `ScreenshotsDebugScenes`, `ScreenshotsPushDebugScenes`, `ExtrasPushDebugScenes`,
/// `ScreenshotsProposalsDebugScenes`, `ScreenshotsHandDebugScenes`, `PageTestDebugScenes`, `DevicePreviewDebugScenes`, `HomeDeviceDebugScenes`, `DeviceCaptureDebugScenes`, `WatchSizeDebugScenes`, `AssistantDebugScenes`,
/// `SuggestionsDebugScenes`, `AssistDebugScenes`, `EverythingDebugScenes`, `NativeTranslationDebugScenes`,
/// `NewLanguagesDebugScenes`, `StudioDebugScenes`, `ClaudeCodeDebugScenes`,
/// `ProductPagesDebugScenes`, `RefreshDebugScenes`, `PageActionDebugScenes`, `TourDebugScenes`, `FreeAppChoiceDebugScenes`, `OverviewDebugScenes`, `ResultsDebugScenes`, `AutopilotBarDebugScenes`, `MenuBarDebugScenes`,
/// `DesignSystemDebugScenes`, `ChartBalloonDebugScenes`, `AppIconDebugScenes`, `LoadingDebugScenes`, `AppleWaitDebugScenes`, `PaywallDebugScenes`, `TranslationsDebugScenes`). Canvas names for states drawn
/// under another id resolve through `DesignSceneAliases`.
struct DebugSceneView: View {
    let id: String

    var body: some View {
        switch id {
        case "apps", "overview":
            DebugMainScene()
        case ToolbarTextChangeDebugScene.id:
            ToolbarTextChangeDebugScene()
        case "apps-badges":
            DebugMainScene(suggestions: SuggestionsSampleData.store())
        case "apps-empty":
            DebugMainScene(services: services { $0.appList = SampleAppListServices(apps: []) }, selectedAppID: nil)
        case "apps-error":
            DebugMainScene(services: services { $0.appList = SampleAppListServices(error: .unauthorized) }, selectedAppID: nil)
        case "lib-loading":
            DebugMainScene(services: services { $0.appList = SampleAppListServices(delay: .seconds(3600)) })
        case "apps-unnamed":
            DebugMainScene(services: services { $0.appList = SampleAppListServices(teamName: DebugFixtures.northpier.name) }, unnamedKey: true)
        default:
            if let scene = Self.madeScene(for: id) {
                scene
            } else {
                ContentUnavailableView("Unknown debug scene", systemImage: "questionmark.square.dashed", description: Text(id))
            }
        }
    }

    private typealias Area = @MainActor (String) -> AnyView?

    /// Connecting, Settings, Review & Push, prices and the app's page.
    private static let pageAreas: [Area] = [
        ConnectDebugScenes.view(for:),
        SetupDebugScenes.view(for:),
        AppleTextsDebugScenes.view(for:),
        SettingsDebugScenes.view(for:),
        HelpDebugScenes.view(for:),
        ReviewPushDebugScenes.view(for:),
        ReviewPushPillDebugScenes.view(for:),
        PricingDebugScenes.view(for:),
        PricingProductPageDebugScenes.view(for:),
        WaysToPayDebugScenes.view(for:),
        PricingSalesDebugScenes.view(for:),
        PricesByCountryDebugScenes.view(for:),
        PurchaseScheduleDebugScenes.view(for:),
        PricingIndexDataDebugScenes.view(for:),
        PricingConfidenceDebugScenes.view(for:),
        PricingDecisionsDebugScenes.view(for:),
        PriceTestDebugScenes.view(for:),
        OfferResultsDebugScenes.view(for:),
        PricingMCPDebugScenes.view(for:),
        NewSubscriptionPricesDebugScenes.view(for:),
        SubscriptionLevelsDebugScenes.view(for:),
        AppPriceDebugScenes.view(for:),
        RetentionDebugScenes.view(for:),
        PromotedPurchasesDebugScenes.view(for:),
        StorePageDebugScenes.view(for:),
        StoreVersionDebugScenes.view(for:),
        SentVersionDebugScenes.view(for:),
        KeywordsDebugScenes.view(for:),
        IdeasDebugScenes.view(for:),
        StorePreviewDebugScenes.view(for:),
        AppInformationDebugScenes.view(for:),
        ScreenshotsDebugScenes.view(for:),
        ScreenshotsPushDebugScenes.view(for:),
        ExtrasPushDebugScenes.view(for:),
        ScreenshotsProposalsDebugScenes.view(for:),
        ScreenshotsHandDebugScenes.view(for:),
        PageTestDebugScenes.view(for:),
        Shots93TopDebugScenes.view(for:),
        Shots94DeviceDebugScenes.view(for:),
        FamilyDebugScenes.view(for:),
        DevicePreviewDebugScenes.view(for:),
        LandscapeDebugScenes.view(for:),
        HomeDeviceDebugScenes.view(for:),
        DeviceCaptureDebugScenes.view(for:),
        WatchSizeDebugScenes.view(for:),
        Shots94ArtDebugScenes.view(for:),
        Shots93PreviewDebugScenes.view(for:),
        StoreArtworkDebugScenes.view(for:),
        AppPreviewHandDebugScenes.view(for:),
    ]

    /// The assistants, Analytics, reviews, events and the window itself.
    private static let otherAreas: [Area] = [
        AssistantDebugScenes.view(for:),
        SuggestionsDebugScenes.view(for:),
        AssistDebugScenes.view(for:),
        EverythingDebugScenes.view(for:),
        NativeTranslationDebugScenes.view(for:),
        NewLanguagesDebugScenes.view(for:),
        StudioDebugScenes.view(for:),
        ClaudeCodeDebugScenes.view(for:),
        AutopilotBarDebugScenes.view(for:),
        ChatRoomDebugScenes.view(for:),
        AnalyticsDebugScenes.view(for:),
        AnalyticsEmptyDebugScenes.view(for:),
        AnalyticsLoopDebugScenes.view(for:),
        CampaignLinksDebugScenes.view(for:),
        ChartBalloonDebugScenes.view(for:),
        ReviewsDebugScenes.view(for:),
        AppleWaitDebugScenes.view(for:),
        EmptyStatesDebugScenes.view(for:),
        AutoReplyDebugScenes.view(for:),
        WatchDebugScenes.view(for:),
        ReleaseDebugScenes.view(for:),
        ReleaseEventsDebugScenes.view(for:),
        SubmitDebugScenes.view(for:),
        InAppEventsDebugScenes.view(for:),
        NominationsDebugScenes.view(for:),
        InAppEventsDeepLinkDebugScenes.view(for:),
        InAppEventsDatesDebugScenes.view(for:),
        InAppEventsSuggestionDebugScenes.view(for:),
        EventArtworkDebugScenes.view(for:),
        ProductPagesDebugScenes.view(for:),
        NavigationDebugScenes.view(for:),
        RefreshDebugScenes.view(for:),
        PageActionDebugScenes.view(for:),
        TourDebugScenes.view(for:),
        FreeAppChoiceDebugScenes.view(for:),
        OverviewDebugScenes.view(for:),
        NextUpDebugScenes.view(for:),
        ResultsDebugScenes.view(for:),
        MenuBarDebugScenes.view(for:),
        DesignSystemDebugScenes.view(for:),
        AppIconDebugScenes.view(for:),
        LoadingDebugScenes.view(for:),
        PaywallDebugScenes.view(for:),
        MCPGapsDebugScenes.view(for:),
        TranslationsDebugScenes.view(for:),
        ChangeAppDebugScenes.view(for:),
        SampleAppDebugScenes.view(for:),
    ]

    /// The scenes made in this launch. Once each: some fill shared stores as
    /// they're made, and making one again would undo what was done in it.
    private static var made: [String: AnyView] = [:]

    private static func madeScene(for id: String) -> AnyView? {
        if let scene = made[id] { return scene }
        let scene = scene(for: id)
        made[id] = scene
        return scene
    }

    /// The first area's scene with this id.
    private static func scene(for id: String) -> AnyView? {
        (pageAreas + otherAreas).lazy.compactMap { $0(id) }.first
    }

    private func services(_ change: (inout WorkspaceServices) -> Void) -> WorkspaceServices {
        var services = WorkspaceServices.debug
        change(&services)
        return services
    }
}
#endif
