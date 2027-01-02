//
//  ScreenshotStudioFamilyTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Screenshots' Studio and its Autopilot for an app only for Mac, Apple
/// Vision Pro or Apple Watch.
@MainActor
@Suite("ScreenshotStudioModel · apps that aren't on iPhone")
struct ScreenshotStudioFamilyTests {
    /// A loaded model on the family's version, without an assistant's
    /// report or live sets. Keep it while using its `studio`.
    private static func model(_ family: AppScreenshotFamily, run: AutopilotRun? = nil) async -> ScreenshotsViewModel {
        let services = StudioTestServices(document: .empty(primary: "en-US"), autopilot: StudioTestFixtures.center(run))
        var context = ScreenshotsContext(primaryLocale: .englishUS, version: ScreenshotsTestFixtures.editableVersion)
        switch family {
        case .iOS: break
        case .mac:
            context.platform = ScreenshotsContext.macPlatform
            context.isMacVersion = true
            context.hasMacVersion = true
        case .vision:
            context.platform = ScreenshotsContext.visionPlatform
            context.hasVisionVersion = true
        case .watch:
            context.isWatchOnly = true
            context.hasWatchApp = true
        }
        let model = ScreenshotsViewModel(app: StudioTestFixtures.app, services: services, context: context)
        await model.load()
        model.renderQueue.cancel()
        return model
    }

    @Test(arguments: FamilyPlanFixtures.withoutIPhone)
    func itShowsAndPlansOnlyTheAppsDevice(family: AppScreenshotFamily) async throws {
        let model = await Self.model(family)
        #expect(model.studio.devices == [family.mainDisplay])

        model.studio.runAutopilot()
        let plan = try #require(model.studio.run?.plan)
        #expect(plan.displayTypes == [family.mainDisplay])
        #expect(model.studio.planDevices(plan) == [family.mainDisplay])
    }

    @Test func anIPhoneAppKeepsItsDevices() async {
        let model = await Self.model(.iOS)
        #expect(model.studio.devices == [.iPhone, .iPhoneDuo, .iPad])
        #expect(model.studio.guidedMakeableParts == GuidedReviewPart.allCases)
        model.studio.runAutopilot()
        #expect(model.studio.run?.plan.displayTypes == [.iPhone, .iPhoneDuo, .iPad])
    }

    /// An App Preview is recorded on iPhone and iPad, and the header and
    /// search artwork shows on iOS and iPadOS.
    @Test(arguments: FamilyPlanFixtures.withoutIPhone)
    func onlyScreenshotsCanBeMade(family: AppScreenshotFamily) async {
        let model = await Self.model(family)
        #expect(model.studio.guidedMakeableParts == [.screenshots])
        model.studio.runAutopilot()
        model.studio.setGuidedMakes(.appPreview, true)
        model.studio.setGuidedMakes(.artwork, true)
        #expect(model.studio.run.map { GuidedReviewPart.parts(of: $0.plan) } == [.screenshots])
    }

    @Test func picksAreMadeOnTheAppsDevice() async {
        let watch = FamilyPlanFixtures.run(.pick, .watch)
        let model = await Self.model(.watch, run: watch)
        #expect(model.studio.pickDevices(watch) == [.watch])
        let mac = FamilyPlanFixtures.run(.pick, .mac)
        #expect(mac.pickTarget(for: "today").displayType == .mac)
        #expect(FamilyPlanFixtures.run(.pick, .vision).pickTarget(for: "today").displayType == .visionPro)
    }

    // MARK: - The Autopilot strip

    private static func strip(_ family: AppScreenshotFamily, assistant: String? = "Claude Code") -> AutopilotStripContent {
        AutopilotStripContent.guided(
            run: nil, appName: "Lumen Journal", assistant: assistant, designProject: nil, hasNewSet: false,
            now: StudioTestFixtures.now, family: family
        )
    }

    @Test func theStripOffersWhatARunMakes() {
        #expect(Self.strip(.iOS).text.hasPrefix("New screenshots, App Preview and header artwork in 3 steps."))
        #expect(Self.strip(.mac).text == "New screenshots in 3 steps. You choose the look and review; Autopilot does the rest.")
        #expect(Self.strip(.vision).text == Self.strip(.mac).text)
        #expect(Self.strip(.watch).text == "New screenshots in 3 steps. You review; Autopilot does the rest.")
        #expect(!Self.strip(.mac, assistant: nil).text.contains("Simulator"))
        #expect(Self.strip(.vision, assistant: nil).text.contains("in Simulator"))
    }

    // MARK: - The set

    @Test func theCurrentSetCountsTheAppsDevice() {
        var builder = StudioTestFixtures.builder(displayType: .mac)
        builder.family = .mac
        let labels = StudioSetSummaryBuilder(preview: builder, templateVersion: 4, captureCount: 0).summary().lines
        #expect(!labels.contains { $0.label == "iPad" || $0.label == "iPhone Duo" })
        #expect(labels.last?.value == "0 on Mac in English")
    }

    @Test func anEmptyAppleWatchSetDoesntPointAtIPhone() {
        #expect(StudioPreviewBuilder.searchNote(on: .watch, hasShots: false, family: .watch) == "Apple Watch screenshots show on the product page.")
        #expect(StudioPreviewBuilder.searchNote(on: .watch, hasShots: false) != StudioPreviewBuilder.searchNote(on: .watch, hasShots: false, family: .watch))
    }
}
#endif
