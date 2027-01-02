//
//  DeviceCapturesViewModelTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Import Captures… for an app on Apple Watch or Apple Vision Pro (board
/// 117): what's stored, when, and that Undo brings the set back.
@MainActor
@Suite("Device captures")
struct DeviceCapturesViewModelTests {
    private static let ultra = PixelSize(width: 422, height: 514)
    private static let series7 = PixelSize(width: 396, height: 484)

    private func files(_ names: [String], _ size: PixelSize) -> [ScreenshotHandChosenFile] {
        names.map { ScreenshotHandTestFiles.chosen($0, size: size) }
    }

    private func live(_ locales: [String], size: PixelSize, count: Int = 2) -> LiveScreenshots {
        LiveScreenshots(screenshotSets: locales.map { locale in
            LiveScreenshotSet(id: "set|\(locale)", locale: locale, displayType: .watch, screenshots: (0..<count).map { slot in
                LiveScreenshot(id: "\(locale)|\(slot)", fileName: "\(slot).png", checksum: "\(locale)-\(slot)", pixelSize: size)
            })
        })
    }

    private func content(_ model: DeviceCapturesViewModel) throws -> DeviceCaptureImport {
        guard case let .files(content) = model.step else { throw Missing.step }
        return content
    }

    private enum Missing: Error { case step }

    // MARK: - Apple Watch

    @Test func appleWatchCapturesGoStraightIntoTheSet() async throws {
        let screenshots = await FamilyTestFixtures.viewModel(.watch)
        let model = screenshots.deviceCaptures
        screenshots.tab = .captures
        model.present(files(["focus.png", "timer.png"], Self.ultra))
        #expect(try content(model).ready.map(\.number) == [1, 2])
        #expect(screenshots.ownCount(locale: "en-US", displayType: .watch) == 0, "nothing before the button")

        await model.continueImport()
        #expect(model.step == nil)
        #expect(screenshots.ownCount(locale: "en-US", displayType: .watch) == 2)
        #expect(screenshots.showsLanguagePage)
        #expect(screenshots.captionToast?.text == "Added 2 screenshots. Nothing is sent yet.")

        await screenshots.undoCaptionToast()
        #expect(screenshots.ownCount(locale: "en-US", displayType: .watch) == 0)
    }

    @Test func theyreNumberedAfterTheOnesThere() async throws {
        let screenshots = await FamilyTestFixtures.viewModel(.watch, live: live(["en-US"], size: Self.ultra, count: 9))
        let model = screenshots.deviceCaptures
        model.present(files(["a.png", "b.png"], Self.ultra))
        let content = try content(model)
        #expect(content.ready.map(\.number) == [10])
        #expect(content.staying.first?.problem == .noRoom(Self.ultra))
        #expect(content.replacedCount == 0)
    }

    @Test func twoSizesAskForOneWithTheOneInUseChosen() async throws {
        let screenshots = await FamilyTestFixtures.viewModel(.watch, live: live(["de-DE"], size: Self.ultra))
        let model = screenshots.deviceCaptures
        model.present(files(["a.png", "b.png", "c.png"], Self.series7) + files(["d.png"], Self.ultra))
        guard case var .size(choice) = model.step else { throw Missing.step }
        #expect(choice.selected == Self.ultra)
        #expect(choice.sizes.map(\.size) == [Self.ultra, Self.series7])
        #expect(choice.sizes[0].title == "422 × 514 px · 1 file")
        #expect(choice.sizes[0].detail == "Ultra 3 and Ultra 4. German already uses it.")
        #expect(choice.sizes[1].detail == "Series 7, 8 and 9. German would need new screenshots in this size.")
        #expect(choice.sizes[0].accessibilityText(isSelected: true, position: 1, of: 2) == "422 by 514 pixels, 1 file, in use, selected, 1 of 2")

        choice.selected = Self.series7
        model.step = .size(choice)
        model.continueWithSize()
        let content = try content(model)
        #expect(content.files.map(\.file.fileName) == ["a.png", "b.png", "c.png"])
        #expect(content.redoNote == "German would need new screenshots in this size.")
    }

    /// Apple keeps one size: the language's ones of another size go.
    @Test func anotherSizeReplacesTheLanguagesOwn() async throws {
        let screenshots = await FamilyTestFixtures.viewModel(.watch, live: live(["en-US"], size: Self.series7))
        let model = screenshots.deviceCaptures
        model.present(files(["a.png"], Self.ultra))
        let content = try content(model)
        #expect(content.replacedCount == 2)
        #expect(content.footer == "They replace the 2 there now, and wait in Review & Push.")
        await model.continueImport()
        #expect(screenshots.ownCount(locale: "en-US", displayType: .watch) == 1)
    }

    // MARK: - Apple Vision Pro

    private func visionModel(captions: [String]) async -> ScreenshotsViewModel {
        var document = ScreenshotsDocument.empty(primary: "en-US")
        for (slot, headline) in captions.enumerated() {
            document.captions.setCaption(ScreenshotCaption(headline: headline, provenance: .written), locale: "en-US", slot: slot)
        }
        return await FamilyTestFixtures.viewModel(.vision, document: document)
    }

    @Test func appleVisionProShowsWhatAtlasMadeBeforeStoringIt() async throws {
        let screenshots = await visionModel(captions: ["Step into a quiet place"])
        let model = screenshots.deviceCaptures
        model.present(files(["low-tide.png", "night-lake.png"], DeviceSpec.visionPro.mainSize))
        #expect(try content(model).ready.map(\.caption) == ["Step into a quiet place", nil])
        await model.continueImport()

        let draft = try #require(model.draft)
        #expect(draft.title == "Atlas made 2 screenshots")
        #expect(draft.useTitle == "Use 2 Screenshots")
        #expect(model.preview(of: draft.items[0]) != nil)
        #expect(model.preview(of: draft.items[1]) == nil, "the capture as it is")
        #expect(screenshots.document?.captures.isEmpty == true)
        #expect(screenshots.capturesStatus == "2 captures")
    }

    @Test func usingThemStoresCapturesCaptionsAndATemplateAndUndoTakesThemBack() async throws {
        let screenshots = await visionModel(captions: ["Step into a quiet place"])
        let model = screenshots.deviceCaptures
        model.present(files(["low-tide.png", "dusk.png", "night-lake.png"], DeviceSpec.visionPro.mainSize))
        await model.continueImport()
        let second = try #require(model.draft?.items[1])
        model.draft?.setHeadline("Choose the light ", for: second.id)
        #expect(model.draft?.editedCount == 1)
        await model.useDraft()

        let document = try #require(screenshots.document)
        #expect(document.screens(on: .visionPro)?.map(\.name) == ["Low tide", "Dusk", "Night lake"])
        #expect(document.screens(on: .visionPro)?.map(\.captionSlot) == [0, 1, nil])
        #expect(document.captions.caption(locale: "en-US", slot: 1)?.headline == "Choose the light")
        #expect(document.captures.hasCaptures(on: .visionPro))
        #expect(document.template != nil)
        #expect(model.draft == nil)
        #expect(screenshots.showsLanguagePage)
        #expect(screenshots.captionToast?.text == "Added 3 screenshots. Nothing is sent yet.")
        // The one left without text is ready to push too.
        let states = screenshots.matrix.row(locale: "en-US", displayType: .visionPro).map(\.state)
        #expect(states == [.notPushed, .notPushed, .notPushed])

        await screenshots.undoCaptionToast()
        #expect(screenshots.document?.captures.isEmpty == true)
        #expect(screenshots.document?.template == nil)
    }

    @Test func leavingStoresNothing() async {
        let screenshots = await visionModel(captions: [])
        let model = screenshots.deviceCaptures
        model.present(files(["low-tide.png"], DeviceSpec.visionPro.mainSize))
        await model.continueImport()
        model.discardDraft()
        #expect(model.draft == nil)
        #expect(screenshots.document?.captures.isEmpty == true)
    }

    // MARK: - The way in

    /// Import Captures… anywhere never opens the iPhone and iPad matching
    /// step for these apps.
    @Test func droppedFilesOpenTheDevicesSheet() async throws {
        let folder = URL.temporaryDirectory.appending(path: "AtlasTests-DeviceCaptures-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        try ScreenshotHandTestFiles.chosen("focus.png", size: Self.ultra).data.write(to: folder.appending(path: "focus.png"))
        let screenshots = await FamilyTestFixtures.viewModel(.watch)
        await screenshots.captures.scan([folder])
        #expect(screenshots.captures.session == nil)
        #expect(try content(screenshots.deviceCaptures).ready.count == 1)
    }

    @Test func startImportOpensThePageAndThePanel() async {
        let screenshots = await FamilyTestFixtures.viewModel(.vision)
        screenshots.showsLanguagePage = true
        screenshots.deviceCaptures.startImport()
        #expect(screenshots.showsDeviceCaptures)
        #expect(screenshots.captures.isImporterPresented)
    }
}
#endif
