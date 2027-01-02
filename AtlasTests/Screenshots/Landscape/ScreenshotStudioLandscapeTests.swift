//
//  ScreenshotStudioLandscapeTests.swift
//  Atlas
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Make Screenshots for an app only for Mac or Apple Vision Pro: the look
/// the plan takes, and what its steps say.
@MainActor
@Suite("ScreenshotStudioModel · landscape setup")
struct ScreenshotStudioLandscapeTests {
    /// Keep it while using its `studio`.
    private static func model(
        _ family: AppScreenshotFamily = .mac, document: ScreenshotsDocument = ScreenshotsSampleDocuments.standard, project: DesignProject? = nil
    ) async -> ScreenshotsViewModel {
        let services = StudioTestServices(document: document, autopilot: StudioTestFixtures.center(project: project))
        let model = ScreenshotsViewModel(app: StudioTestFixtures.app, services: services, context: FamilyTestFixtures.context(family))
        await model.load()
        model.renderQueue.cancel()
        model.studio.runGuidedAutopilot()
        return model
    }

    @Test func aNewPlanKeepsTheSetsLook() async {
        let model = await Self.model()
        model.studio.prepareLandscapeLook(on: .mac)
        #expect(model.studio.run?.plan.screenshotStyle == .keep)
        #expect(model.studio.chosenLook(on: .mac) == .current(.above))
        #expect(model.studio.run?.plan.stopsToChoose == false, "The tile is what Atlas makes")
    }

    @Test func withoutATemplateItTakesCaptionAbove() async {
        let model = await Self.model(document: .empty(primary: "en-US"))
        model.studio.prepareLandscapeLook(on: .mac)
        #expect(model.studio.shotTemplatePicks == [.above])
        #expect(model.studio.chosenLook(on: .mac) == .starter(.above))
    }

    @Test func aDesignProjectStillStopsForItsLooks() async {
        let model = await Self.model(project: StudioDebugRuns.northpier)
        model.studio.prepareLandscapeLook(on: .mac)
        #expect(model.studio.run?.plan.stopsToChoose == true)
    }

    @Test func choosingALookIsWhatTheRunMakes() async {
        let model = await Self.model()
        model.studio.prepareLandscapeLook(on: .mac)
        model.studio.chooseLook(.starter(.boldStack))
        #expect(model.studio.run?.plan.screenshotStyle == .templates)
        #expect(model.studio.shotTemplatePicks == [.boldStack])
        // Opening the sheet again keeps the choice.
        model.studio.prepareLandscapeLook(on: .mac)
        #expect(model.studio.chosenLook(on: .mac) == .starter(.boldStack))
        model.studio.chooseLook(.starter(.cinema))
        #expect(model.studio.shotTemplatePicks == [.cinema], "One look, not a list")
    }

    @Test func oneFromAllTheTemplatesIsShownAndChosen() async {
        let model = await Self.model()
        model.studio.prepareLandscapeLook(on: .mac)
        model.studio.chooseLook(TemplateStarter.poster)
        #expect(model.studio.landscapeLooks(on: .mac).last == .starter(.poster))
        #expect(model.studio.chosenLook(on: .mac) == .starter(.poster))
        model.studio.chooseLook(TemplateStarter.above)
        #expect(model.studio.chosenLook(on: .mac) == .current(.above))
        #expect(model.studio.run?.plan.screenshotStyle == .keep)
    }

    // MARK: - Texts

    @Test func howManySaysItsTheNumberYouHave() async throws {
        let model = await Self.model()
        var plan = try #require(model.studio.run?.plan)
        let count = try #require(model.document?.slotCount)
        #expect(plan.screensPerLanguage == count)
        #expect(model.studio.screenCountText(plan, client: "Claude Code") == "\(count), the number you have now")
        plan.screens.removeLast()
        #expect(model.studio.screenCountText(plan, client: "Claude Code") == "\(plan.screensPerLanguage)")
        plan.screens = []
        #expect(model.studio.screenCountText(plan, client: "Claude Code") == "Claude Code picks the screens")
    }

    @Test func languagesNameFourAndCountTheRest() {
        let codes = ["en-US", "de-DE", "fr-FR", "nl-NL", "it", "ja", "ko"]
        #expect(ScreenshotStudioModel.languagesText(codes).hasSuffix(" and 3 more"))
        #expect(!ScreenshotStudioModel.languagesText(Array(codes.prefix(5))).contains("more"), "Never \"and 1 more\"")
        #expect(!ScreenshotStudioModel.languagesText(["en-US"]).contains("and"))
    }

    /// The same language twice says which is which.
    @Test func twoEnglishesAreTwoNames() {
        #expect(ScreenshotStudioModel.languagesText(["en-US", "en-GB"]) == "English (U.S.) and English (U.K.)")
        #expect(ScreenshotStudioModel.languagesText(["en-US"]) == "English")
    }

    @Test func theButtonCountsEveryLanguage() async throws {
        let model = await Self.model()
        var plan = try #require(model.studio.run?.plan)
        let count = plan.screensPerLanguage * plan.localeCodes.count
        #expect(ScreenshotStudioModel.makeTitle(plan) == "Make \(count) Screenshots")
        plan.screens = []
        #expect(ScreenshotStudioModel.makeTitle(plan) == "Make Screenshots")
    }

    @Test func theFooterSaysHowManyAndHowLong() async throws {
        let model = await Self.model()
        let run = try #require(model.studio.run)
        let count = run.plan.screensPerLanguage * run.plan.localeCodes.count
        let estimate = model.studio.makeEstimate(run)
        #expect(estimate.hasPrefix("\(count) screenshots, about "))
        #expect(estimate.hasSuffix(" minutes"))
    }
}
#endif
