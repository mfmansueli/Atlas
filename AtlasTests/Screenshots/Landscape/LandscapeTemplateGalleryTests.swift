//
//  LandscapeTemplateGalleryTests.swift
//  Atlas
//

#if DEBUG
import CoreGraphics
import Foundation
import Testing
@testable import Atlas

/// The gallery of a Mac or Apple Vision Pro app: its cards show the app's
/// own windows and captions, or the drawn example's before it has any.
@MainActor
@Suite("Landscape template gallery")
struct LandscapeTemplateGalleryTests {
    private static func document(_ display: ScreenshotDisplayType) -> ScreenshotsDocument {
        var document = ScreenshotsSampleDocuments.standard
        SampleEveryDevice.addMac(to: &document, locales: ScreenshotsSampleData.scope)
        document.captures = CaptureIndex(captures: document.captures.captures.filter { $0.displayType == display })
        return document
    }

    @Test func onlyMacAndVisionAppsGetIt() async {
        #expect(await FamilyTestFixtures.viewModel(.mac).landscapeDisplay == .mac)
        #expect(await FamilyTestFixtures.viewModel(.vision).landscapeDisplay == .visionPro)
        #expect(await FamilyTestFixtures.viewModel(.iOS).landscapeDisplay == nil)
        #expect(await FamilyTestFixtures.viewModel(.watch).landscapeDisplay == nil)
    }

    @Test func aCardShowsThreeOfTheAppsOwnWindows() async {
        let model = await FamilyTestFixtures.viewModel(.mac, document: Self.document(.mac))
        let shots = model.templateShots(.boldStack, on: .mac)
        #expect(shots.count == 3)
        #expect(shots.allSatisfy { !$0.isExample && $0.job.capture?.displayType == .mac })
        #expect(shots.map(\.job.capture?.slot) == [0, 1, 2])
        #expect(shots.first?.headline == model.document?.captions.caption(locale: "en-US", slot: 0)?.headline)
        #expect(shots.allSatisfy { $0.aspect == 1.6 })
    }

    @Test func fewerCapturesTakeTurns() async {
        var document = Self.document(.mac)
        document.captures = CaptureIndex(captures: document.captures.captures.filter { $0.slot < 2 })
        let model = await FamilyTestFixtures.viewModel(.mac, document: document)
        #expect(model.templateShots(.above, on: .mac).map(\.job.capture?.slot) == [0, 1, 0])
    }

    @Test(arguments: [(AppScreenshotFamily.mac, ScreenshotDisplayType.mac), (.vision, .visionPro)])
    func withNoCapturesItsADrawnExample(family: AppScreenshotFamily, display: ScreenshotDisplayType) async throws {
        var document = ScreenshotsSampleDocuments.standard
        document.captures = CaptureIndex(captures: [])
        let model = await FamilyTestFixtures.viewModel(family, document: document)
        let shots = model.templateShots(.above, on: display)
        #expect(shots.count == 3)
        let areExamples = shots.allSatisfy(\.isExample)
        #expect(areExamples)
        let first = try #require(shots.first)
        let image = try #require(TemplateExample.image(of: first.job, pixelWidth: 320))
        #expect(image.width == 320)
    }

    @Test func theCountIsOfTheOnesThatWork() async {
        let model = await FamilyTestFixtures.viewModel(.mac)
        #expect(model.landscapeCount(on: .mac) == "12 templates")
        #expect(model.landscapeCount(on: .visionPro) == "7 templates")
    }

    @Test func everyLookIsShownWithTheSecondScreen() async throws {
        let model = await FamilyTestFixtures.viewModel(.mac, document: Self.document(.mac))
        let current = try #require(model.lookShot(nil, on: .mac, palette: nil))
        let bold = try #require(model.lookShot(.boldStack, on: .mac, palette: nil))
        #expect(current.headline == bold.headline)
        #expect(current.job.capture?.id == bold.job.capture?.id)
        #expect(current.job.capture?.slot == 1)
        #expect(current.id != bold.id)
    }

    /// The two small screenshots end where the large one does.
    @Test(arguments: [CGFloat(1.6), 4.0 / 3.0], [CGFloat(330), 420, 700])
    func theSmallOnesLineUpWithTheLarge(aspect: CGFloat, width: CGFloat) {
        let large = LandscapeTemplatePreview.largeWidth(in: width, aspect: aspect)
        let small = width - large - Metrics.templateShotGap
        #expect(abs(large / aspect - (2 * small / aspect + Metrics.templateShotGap)) < 0.01)
    }

    @Test func voiceOverSaysTheStateThenTheLine() {
        #expect(
            LandscapeTemplateCard.label(.boldStack, display: .mac, isInUse: false)
                == "Bold Stack, template, not in use. Heavy type, and a window that leans in."
        )
        #expect(LandscapeTemplateCard.label(.above, display: .mac, isInUse: true).hasPrefix("Caption above window, template, in use."))
    }
}
#endif
