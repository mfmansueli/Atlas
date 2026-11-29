//
//  InAppTextsFindingIntentTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// A finding that's fixed on the paywall (Open In-App Texts) opens Store
/// Page on In-App Texts, not on the editor.
@MainActor
@Suite("Analytics · Open In-App Texts")
struct InAppTextsFindingIntentTests {
    private let origin = AnalyticsOrigin(appID: "app", text: "Downloads → trials fell from 9% to 4%.", tab: .whatToTry)

    @Test func theFindingOpensInAppTextsWithAnIntent() throws {
        let navigator = WorkspaceNavigator(section: .analytics)
        navigator.follow(.inAppTexts, origin: origin)
        #expect(navigator.section == .storePage)
        #expect(navigator.intent == .showInAppTexts)
        #expect(navigator.requestedAppID == "app")
        #expect(try #require(navigator.analyticsOrigin).section == .storePage)
    }

    @Test func theStorePageTakesTheIntent() {
        #expect(StorePageViewModel.handles(.showInAppTexts))
    }

    @Test func theStorePageSwitchesToInAppTextsOnceLoaded() async {
        let model = StorePageViewModel(
            app: StorePageContentFixtures.app, services: FakeStorePageServices(contents: [StorePageContentFixtures.editable]), queue: ChangeQueue()
        )
        model.handle(.showInAppTexts)
        #expect(model.mode == .editor, "waits for the page to load")
        await model.load()
        #expect(model.mode == .inAppTexts)
    }
}
