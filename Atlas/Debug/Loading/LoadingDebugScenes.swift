//
//  LoadingDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// The loading states' DEBUG scenes (`-AtlasDebugScene <id>`): each
/// section or sheet while its data is still on its way from App Store
/// Connect, held there for a day so the skeleton can be looked at.
///
/// - `shots-loading`: the Screenshots section (Overview's is `ov-load`); `texts-loading`: Store Page's In-App Purchase
///   texts; `ev-loading`: In-App Events; `ft-loading`: Nominations;
///   `info-loading`: App Information; `priv-urls-loading`: App
///   Privacy's URLs.
/// - `rp-loading`: Review & Push checking the screenshots;
///   `submit-loading`: Submit for Review reading what's ready, 5 of 7;
///   `assets-loading`: the Asset Library; `paywall-loading`: the plans.
///
/// The others live with their sections: `lib-loading`, `store-loading`,
/// `cp-loading`, `a11y-loading`, `rv-loading`, `an-loading`,
/// `pricing-skeleton`.
enum LoadingDebugScenes {
    static let ids = [
        "shots-loading", "texts-loading", "ev-loading", "ft-loading", "info-loading", "priv-urls-loading",
        "rp-loading", "submit-loading", "assets-loading", "paywall-loading",
    ]

    /// Long enough that nothing arrives while a scene is looked at.
    static let hold: Duration = .seconds(24 * 60 * 60)

    @MainActor
    static func view(for id: String) -> AnyView? {
        sectionScene(id) ?? sheetScene(id)
    }

    @MainActor
    private static func sectionScene(_ id: String) -> AnyView? {
        switch id {
        case "shots-loading":
            return main(section: .screenshots) { $0.storePage = SampleStorePageServices(delay: hold) }
        case "texts-loading":
            var storePage = SampleStorePageServices()
            storePage.inAppTextsDelay = hold
            storePage.opening = SampleStorePageServices.Opening { $0.mode = .inAppTexts }
            return main(section: .storePage) { $0.storePage = storePage }
        case "ev-loading":
            var events = SampleInAppEventsServices()
            events.delay = hold
            return main(section: .inAppEvents, events: InAppEventsStore()) { $0.inAppEvents = events }
        case "ft-loading":
            var nominations = SampleNominationsServices()
            nominations.delay = hold
            return main(section: .nominations) { $0.nominations = nominations }
        case "info-loading":
            return main(section: .appInformation) { $0.appInformation = SampleAppInformationServices(delay: hold) }
        case "priv-urls-loading":
            var information = SampleAppInformationServices()
            information.privacyURLsDelay = hold
            information.opening = SampleAppInformationServices.Opening { model in
                model.page = .appPrivacy
                model.privacy.tab = .urls
            }
            return main(section: .appInformation) { $0.appInformation = information }
        default:
            return nil
        }
    }

    @MainActor
    private static func sheetScene(_ id: String) -> AnyView? {
        switch id {
        case "rp-loading":
            let base = SampleScreenshotsServices()
            base.documentDelay = hold
            let push = DebugScreenshotPushServices(script: SampleScreenshotUploadScript(), images: DebugScreenshotImages(fonts: base.fonts))
            var storePage = SampleStorePageServices()
            storePage.screenshots = DebugPushingScreenshotsServices(base: base, push: push)
            return main(section: .overview, pendingChanges: [], presentedSheet: .review) { $0.storePage = storePage }
        case "submit-loading":
            var release = SampleReleaseServices()
            release.reviewHold = [.submissions, .pages]
            ReleaseDebugLaunch.pending = ReleaseDebugLaunch(opens: .version)
            return main(section: .overview) { $0.release = release }
        case "assets-loading":
            let model = AssetLibraryModel(appID: DebugFixtures.AppID.lumen, appName: "Lumen Journal", manager: DebugAssetLibraryFiles(delay: hold))
            return AnyView(AssetLibrarySheet(model: model))
        case "paywall-loading":
            let entitlements = Entitlements(store: DebugProStore(offersDelay: hold))
            return AnyView(PaywallSheet(model: PaywallModel(context: .autopilot, entitlements: entitlements)) { _ in })
        default:
            return nil
        }
    }

    @MainActor
    private static func main(
        section: AppWorkspaceSection,
        events: InAppEventsStore? = nil,
        pendingChanges: [PendingChange] = DebugWorkspace.pendingChanges,
        presentedSheet: WorkspaceSheet? = nil,
        change: (inout WorkspaceServices) -> Void
    ) -> AnyView {
        var services = WorkspaceServices.debug
        change(&services)
        return AnyView(DebugMainScene(
            services: services, section: section, pendingChanges: pendingChanges, events: events ?? SampleInAppEventsData.store(),
            presentedSheet: presentedSheet
        ))
    }
}
#endif
