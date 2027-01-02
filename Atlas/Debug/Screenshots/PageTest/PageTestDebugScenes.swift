//
//  PageTestDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Page tests, board 122, as DEBUG scenes (`-AtlasDebugScene <id>`), on
/// Lumen Journal's page:
///
/// - `te-set`: preparing one, Version A with new screenshots and Version B
///   with new screenshots and icon.
/// - `te-icon`: Version B's icon isn't in the app.
/// - `te-run`: “Warm colors”, day 12.
/// - `te-apply`: Use Version B… over it; `te-missed`: the same, where Apple
///   refuses the version being prepared once.
/// - `te-done`: Version B was used, its icon is left.
/// - `te-load`, `te-err`: reading it; Apple didn't answer.
/// - `te-outside`: a running test made outside Atlas, of the search image.
/// - `te-wait`: a test made and not with App Review yet.
/// - `te-version`, `te-people`, `te-submit`, `te-stop`: the sheets the board
///   doesn't draw.
/// - `te-suggest`: an assistant suggests using Version B.
enum PageTestDebugScenes {
    static let ids: [String] = [
        "te-set", "te-icon", "te-run", "te-apply", "te-missed", "te-done", "te-load", "te-err", "te-outside", "te-wait", "te-version",
        "te-people", "te-submit", "te-stop", "te-suggest",
    ]

    /// Each scene built once: the app asks for its view again, and a second
    /// made-up App Store Connect wouldn't know what the first was told.
    @MainActor private static var built: [String: AnyView] = [:]

    @MainActor
    static func view(for id: String) -> AnyView? {
        guard ids.contains(id) else { return nil }
        if let view = built[id] { return view }
        let view = scene(pageTests(for: id)) { await open(id, $0) }
        built[id] = view
        return view
    }

    // MARK: - What Apple has

    @MainActor
    private static func pageTests(for id: String) -> SamplePageTestServices {
        var services = SamplePageTestServices(store: SamplePageTestAppStore(test(for: id), refusesNext: id == "te-missed"))
        services.buildNumber = "204"
        PageTestSuggestionStore.shared.remove(for: SampleApps.AppID.lumen)
        switch id {
        case "te-set", "te-submit", "te-people", "te-version":
            services.drafts.keep(PageTestDebugDrafts.twoVersions(in: services.files), for: SampleApps.AppID.lumen)
        case "te-icon":
            services.icons = []
            services.drafts.keep(PageTestDebugDrafts.missingIcon(in: services.files), for: SampleApps.AppID.lumen)
        case "te-load":
            services.beforeAnswering = { try await Task.sleep(for: .seconds(3600)) }
        case "te-err":
            services.beforeAnswering = { throw AppStoreConnectError.server(statusCode: 500, detail: nil) }
        case "te-suggest":
            PageTestSuggestionStore.shared.put(suggestion, for: SampleApps.AppID.lumen)
        default: break
        }
        return services
    }

    private static func test(for id: String) -> PageTestAtApple? {
        switch id {
        case "te-set", "te-icon", "te-submit", "te-people", "te-version", "te-load", "te-err": nil
        case "te-apply", "te-missed": SamplePageTestData.running(appPreviews: true)
        case "te-done": used
        case "te-outside": outside
        case "te-wait": waiting
        default: SamplePageTestData.running()
        }
    }

    /// Version B is on the page since today.
    private static var used: PageTestAtApple {
        var test = SamplePageTestData.running()
        test.experiment.state = "COMPLETED"
        test.experiment.endDate = SamplePageTestData.today
        test.versions[1].treatment.promotedDate = SamplePageTestData.today
        return test
    }

    private static var waiting: PageTestAtApple {
        var test = SamplePageTestData.running()
        test.experiment.state = "PREPARE_FOR_SUBMISSION"
        test.experiment.startDate = nil
        return test
    }

    /// Made in App Store Connect: a name of its own, and only a new search
    /// image.
    private static var outside: PageTestAtApple {
        PageTestAtApple(
            experiment: ProductPageExperiment(
                id: "outside-test", name: "Search image, November", platform: StorePageVersion.iOSPlatform, state: "APPROVED", trafficProportion: 40,
                reviewRequired: true, startDate: SamplePageTestData.today.addingTimeInterval(-33 * 86400)
            ),
            versions: [PageTestVersionAtApple(
                treatment: ProductPageTreatment(id: "outside-version", name: "Outcome"),
                languages: [ProductPageTreatmentLocalization(
                    id: "outside-language", locale: ScreenshotsSampleData.primary,
                    placements: [AssetLibraryPlacement(id: "outside-placement", placementType: ProductPageTestPlacement.searchResults.placementType)]
                )]
            )]
        )
    }

    private static var suggestion: PageTestSuggestion {
        PageTestSuggestion(
            id: "pts-scene", action: .use(testID: SamplePageTestData.testID, versionID: "sample-version-b", title: PageTestDraft.title(at: 1)),
            client: "Claude Code", why: "You said App Store Connect shows it performing better after 12 days.",
            layers: SuggestionLayers(details: "Results aren’t in Apple’s API, so this comes from what you read there.", confidence: .fairlySure)
        )
    }

    // MARK: - What's open

    @MainActor
    private static func open(_ id: String, _ model: ScreenshotsViewModel) async {
        model.openPageTest()
        guard let pageTest = model.pageTest, !["te-load", "te-err"].contains(id) else { return }
        await pageTest.load()
        switch id {
        case "te-apply", "te-missed": pageTest.sheet = .use("sample-version-b")
        case "te-version": pageTest.sheet = .version(pageTest.draft.versions.last?.id)
        case "te-people": pageTest.sheet = .people
        case "te-submit": pageTest.sheet = .submit
        case "te-stop": pageTest.sheet = .confirm(.stop)
        default: break
        }
    }

    @MainActor
    private static func scene(
        _ pageTests: SamplePageTestServices, opening: @escaping @MainActor (ScreenshotsViewModel) async -> Void
    ) -> AnyView {
        ScreenshotsDocumentCenter.shared.diskStore = nil
        let screenshots = SampleScreenshotsServices(opening: ScreenshotsSampleOpening(opening), documentCenter: ScreenshotsDocumentCenter.shared)
        screenshots.drawsPushedLiveSets = true
        screenshots.opensLanguagePage = true
        var storePage = SampleStorePageServices()
        storePage.screenshots = SamplePushingScreenshotsServices(
            base: screenshots,
            push: SampleScreenshotPushServices(folder: SampleFolder(root: nil)) { [storePage] app in
                try await ScreenshotsContext(content: storePage.content(for: app, versionID: nil))
            },
            pageTests: pageTests
        )
        var services = WorkspaceServices.debug
        services.storePage = storePage
        return AnyView(DebugMainScene(services: services, section: .screenshots, pendingChanges: DebugWorkspace.pendingChanges))
    }
}
#endif
