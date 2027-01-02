//
//  DeviceCaptureImportTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// The words of Import Captures…'s sheet (README-DS §32), for what Apple
/// takes and what it doesn't.
@Suite("Device capture import")
struct DeviceCaptureImportTests {
    private static let half = PixelSize(width: 211, height: 257)

    private func file(_ name: String, _ size: PixelSize, on device: DeviceSpec.Device, number: Int? = nil, caption: String? = nil) -> DeviceCaptureFile {
        let file = ScreenshotHandTestFiles.chosen(name, size: size)
        return DeviceCaptureFile(file: file, problem: DeviceCaptureProblem(file, on: device), number: number, caption: caption)
    }

    private func sheet(_ device: DeviceSpec.Device, _ files: [DeviceCaptureFile]) -> DeviceCaptureImport {
        DeviceCaptureImport(device: device, language: "English (U.S.)", files: files)
    }

    @Test func appleWatchCapturesAreTheScreenshots() {
        let size = DeviceSpec.watch.mainSize
        let content = sheet(.watch, (1...5).map { (number: Int) in file("\(number).png", size, on: .watch, number: number) })
        #expect(content.title == "Import 5 captures")
        #expect(content.message == "They become English (U.S.) screenshots as they are. Atlas adds nothing to them.")
        #expect(content.readyTitle == "422 × 514 px · Ultra 3 and Ultra 4")
        #expect(content.footer == "They wait in Review & Push.")
        #expect(content.actionTitle == "Add 5 Screenshots")
        #expect(content.ready.first?.fact == "Screenshot 1")
        #expect(content.ready.first?.accessibilityText(on: .watch) == "1.png, screenshot 1, ready")
        #expect(content.announcement == "Import 5 captures")
    }

    @Test func wrongSizesComeFirstAndTheGoodOnesGoOn() {
        let vision = DeviceSpec.visionPro.mainSize
        let content = sheet(.visionPro, [
            file("low-tide.png", vision, on: .visionPro, caption: "Step into a quiet place"),
            file("dusk.png", PixelSize(width: 1920, height: 1080), on: .visionPro),
            file("pine-wood.png", PixelSize(width: 2732, height: 2048), on: .visionPro),
            file("night-lake.png", vision, on: .visionPro),
        ])
        #expect(content.title == "Import 2 of 4 captures")
        #expect(content.message == "Apple takes only 3840 × 2160 px for Apple Vision Pro. Atlas doesn’t stretch images.")
        #expect(content.files.map(\.file.fileName) == ["dusk.png", "pine-wood.png", "low-tide.png", "night-lake.png"])
        #expect(content.stayingTitle == "Wrong size")
        #expect(content.readyTitle == "Ready")
        #expect(content.staying[0].fact == "1920 × 1080 px")
        #expect(content.staying[0].problem?.advice(on: .visionPro) == "Half the size Apple needs. Capture it again.")
        #expect(content.staying[1].problem?.advice(on: .visionPro) == "This is an iPad size.")
        #expect(content.footer == "2 stay out.")
        #expect(content.actionTitle == "Continue with 2")
        #expect(content.ready[0].fact == "Caption: Step into a quiet place")
        #expect(content.ready[0].isComplete)
        #expect(content.ready[1].fact == "No caption yet")
        #expect(!content.ready[1].isComplete)
        #expect(content.announcement == "Import 2 of 4 captures. 2 have the wrong size.")
        #expect(content.staying[0].accessibilityText(on: .visionPro).hasPrefix("dusk.png, wrong size, 1920 by 1080 pixels"))
    }

    @Test func everyAppleVisionProCaptureFits() {
        let content = sheet(.visionPro, [file("a.png", DeviceSpec.visionPro.mainSize, on: .visionPro, caption: "A")])
        #expect(content.title == "Import 1 capture")
        #expect(content.readyTitle == "English (U.S.) · 3840 × 2160 px")
        #expect(content.footer == nil)
        #expect(content.actionTitle == "Continue")
    }

    @Test func noneFitsSaysTheSizesThatWork() {
        let content = sheet(.watch, [file("focus.png", Self.half, on: .watch), file("timer.png", Self.half, on: .watch)])
        #expect(content.title == "None of these fit")
        #expect(content.message == "Apple Watch screenshots must be one of 6 exact sizes. Atlas doesn’t stretch images.")
        #expect(content.files[0].problem?.advice(on: .watch) == "Half the size Apple needs. Capture it again at full size.")
        #expect(content.sizesNote == "Sizes that work: 422 × 514, 416 × 496, 410 × 502, 396 × 484, 368 × 448, and 312 × 390 px."
            || content.sizesNote == "Sizes that work: 422 × 514, 416 × 496, 410 × 502, 396 × 484, 368 × 448 and 312 × 390 px.")
        #expect(content.actionTitle == nil)
        #expect(content.footer == nil)
    }

    /// A size no device has says only the size.
    @Test func anUnknownSizeSaysOnlyItsSize() {
        let odd = file("odd.png", PixelSize(width: 700, height: 300), on: .visionPro)
        #expect(odd.fact == "700 × 300 px")
        #expect(odd.problem?.advice(on: .visionPro) == nil)
    }

    @Test func aFileThatIsntAnImageSaysSo() {
        let text = ScreenshotHandChosenFile(fileName: "notes.png", data: Data("hello".utf8))
        #expect(DeviceCaptureProblem(text, on: .watch) == .unreadable)
        let content = sheet(.watch, [DeviceCaptureFile(file: text, problem: .unreadable)])
        #expect(content.stayingTitle == "Can’t be used")
    }

    @Test func aFileNamesItsScreen() {
        #expect(DeviceCapturePlacement.screenName(of: "low-tide.png") == "Low tide")
        #expect(DeviceCapturePlacement.screenName(of: "Night_lake 2.jpeg") == "Night lake 2")
    }

    @Test func newFilesTakeTheNextFreeCaptions() {
        let places = DeviceCapturePlacement.placements(for: ["low-tide.png", "dusk.png"], screens: [])
        #expect(places.map { $0?.screen } == [0, 1])
        #expect(places.map { $0?.captionSlot } == [0, 1])
    }

    /// A file named like a screen takes its place and keeps its caption; the
    /// others go after the last.
    @Test func aFileNamedLikeAScreenTakesItsPlace() {
        let screens = [DeviceScreen(name: "Low tide", captionSlot: 2), DeviceScreen(name: "Dusk", captionSlot: 0)]
        let places = DeviceCapturePlacement.placements(for: ["dusk.png", "pine-wood.png"], screens: screens)
        #expect(places[0] == DeviceCapturePlacement(screen: 1, name: "Dusk", captionSlot: 0))
        #expect(places[1] == DeviceCapturePlacement(screen: 2, name: "Pine wood", captionSlot: 1))
    }

    @Test func pastTenStaysOut() {
        let screens = (0..<9).map { (slot: Int) in DeviceScreen(name: "Screen \(slot)", captionSlot: slot) }
        let places = DeviceCapturePlacement.placements(for: ["a.png", "b.png"], screens: screens)
        #expect(places[0]?.screen == 9)
        #expect(places[1] == nil)
    }
}
#endif
