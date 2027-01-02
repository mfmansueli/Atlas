//
//  DeviceSpecTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Board 94's one table of screenshot sizes: each device's size, the
/// sizes it also takes (turned where the device turns), its App Store
/// Connect set, and iPhone Duo's two displays in one set.
@Suite("DeviceSpec")
struct DeviceSpecTests {
    @Test func everyDeviceHasOneSpecInMenuOrder() {
        #expect(DeviceSpec.all.map(\.id) == DeviceSpec.Device.allCases)
        for device in DeviceSpec.Device.allCases {
            #expect(device.spec.id == device)
        }
    }

    @Test func mainSizesMatchTheTable() {
        #expect(DeviceSpec.iPhone.mainSize == PixelSize(width: 1320, height: 2868))
        #expect(DeviceSpec.iPhoneDuoOuter.mainSize == PixelSize(width: 1398, height: 2034))
        #expect(DeviceSpec.iPhoneDuoInner.mainSize == PixelSize(width: 2007, height: 2853))
        #expect(DeviceSpec.iPad.mainSize == PixelSize(width: 2064, height: 2752))
        #expect(DeviceSpec.mac.mainSize == PixelSize(width: 2880, height: 1800))
        #expect(DeviceSpec.visionPro.mainSize == PixelSize(width: 3840, height: 2160))
        #expect(DeviceSpec.watch.mainSize == PixelSize(width: 422, height: 514))
        #expect(DeviceSpec.iPhone.mainSizeTitle == "1320 × 2868 px")
    }

    @Test func requiredAndOptional() {
        #expect(DeviceSpec.iPhone.isRequired)
        #expect(DeviceSpec.iPad.isRequired)
        #expect(DeviceSpec.mac.isRequired)
        #expect(DeviceSpec.visionPro.isRequired)
        #expect(DeviceSpec.watch.isRequired)
        #expect(!DeviceSpec.iPhoneDuoOuter.isRequired)
        #expect(!DeviceSpec.iPhoneDuoInner.isRequired)
    }

    @Test func iPhoneAcceptsItsSizesUprightAndTurned() {
        let spec = DeviceSpec.iPhone
        #expect(spec.accepts(PixelSize(width: 1320, height: 2868)))
        #expect(spec.accepts(PixelSize(width: 2868, height: 1320)))
        #expect(spec.accepts(PixelSize(width: 1290, height: 2796)))
        #expect(spec.accepts(PixelSize(width: 2736, height: 1260)))
        #expect(!spec.accepts(PixelSize(width: 1179, height: 2556)))
        #expect(!spec.accepts(PixelSize(width: 2064, height: 2752)))
    }

    @Test func iPadAcceptsTurnedSizes() {
        #expect(DeviceSpec.iPad.accepts(PixelSize(width: 2752, height: 2064)))
        #expect(DeviceSpec.iPad.accepts(PixelSize(width: 2732, height: 2048)))
    }

    @Test func macAndVisionProDontTurn() {
        #expect(DeviceSpec.mac.accepts(PixelSize(width: 1280, height: 800)))
        #expect(!DeviceSpec.mac.accepts(PixelSize(width: 1800, height: 2880)))
        #expect(DeviceSpec.visionPro.accepts(PixelSize(width: 3840, height: 2160)))
        #expect(!DeviceSpec.visionPro.accepts(PixelSize(width: 2160, height: 3840)))
    }

    @Test func watchTakesEachModelsSizeButNotTurned() {
        let spec = DeviceSpec.watch
        for size in [(422, 514), (416, 496), (410, 502), (396, 484), (368, 448), (312, 390)] {
            #expect(spec.accepts(PixelSize(width: size.0, height: size.1)))
        }
        #expect(!spec.accepts(PixelSize(width: 514, height: 422)))
        #expect(spec.sameSizeInEveryLanguage)
    }

    @Test func specsForADisplayType() {
        #expect(DeviceSpec.specs(for: .iPhoneDuo).map(\.id) == [.iPhoneDuoOuter, .iPhoneDuoInner])
        #expect(DeviceSpec.specs(for: .iPhone).map(\.id) == [.iPhone])
        #expect(DeviceSpec.specs(for: .watch).map(\.id) == [.watch])
        #expect(DeviceSpec.Device.iPhoneDuoOuter.displayType == .iPhoneDuo)
        #expect(DeviceSpec.Device.iPhoneDuoInner.displayType == .iPhoneDuo)
    }

    @Test func iPhoneDuoTellsItsDisplayBySize() {
        #expect(DeviceSpec.spec(for: PixelSize(width: 1398, height: 2034), on: .iPhoneDuo)?.id == .iPhoneDuoOuter)
        #expect(DeviceSpec.spec(for: PixelSize(width: 2034, height: 1398), on: .iPhoneDuo)?.id == .iPhoneDuoOuter)
        #expect(DeviceSpec.spec(for: PixelSize(width: 2007, height: 2853), on: .iPhoneDuo)?.id == .iPhoneDuoInner)
        #expect(DeviceSpec.spec(for: PixelSize(width: 2853, height: 2007), on: .iPhoneDuo)?.id == .iPhoneDuoInner)
        #expect(DeviceSpec.spec(for: PixelSize(width: 1320, height: 2868), on: .iPhoneDuo) == nil)
    }

    @Test func iPhoneDuoSetTakesBothDisplaysSizes() {
        let sizes = DeviceSpec.acceptedSizes(for: .iPhoneDuo)
        #expect(sizes.contains(PixelSize(width: 1398, height: 2034)))
        #expect(sizes.contains(PixelSize(width: 2007, height: 2853)))
        // The inner display, which templates render, first.
        #expect(sizes.first == PixelSize(width: 2007, height: 2853))
    }

    @Test func deviceForADisplayTypeKeepsTheDuoDisplayInView() {
        #expect(DeviceSpec.Device(displayType: .iPhoneDuo) == .iPhoneDuoInner)
        #expect(DeviceSpec.Device(displayType: .iPhoneDuo, keeping: .iPhoneDuoOuter) == .iPhoneDuoOuter)
        #expect(DeviceSpec.Device(displayType: .iPad, keeping: .iPhoneDuoOuter) == .iPad)
    }

    @Test func acceptedSizesTitleListsThemAll() {
        #expect(DeviceSpec.iPhone.acceptedSizesTitle == "1320 × 2868, 1290 × 2796 or 1260 × 2736")
        #expect(DeviceSpec.visionPro.acceptedSizesTitle == "3840 × 2160")
    }

    @Test func wrongSizeSaysWhatTheDeviceTakes() {
        let problem = DeviceSpec.iPhone.wrongSizeProblem(PixelSize(width: 1179, height: 2556))
        #expect(problem.contains("1179 × 2556"))
        #expect(problem.contains("1320 × 2868, 1290 × 2796 or 1260 × 2736"))
        #expect(problem.contains("upright or turned"))
        #expect(!DeviceSpec.visionPro.wrongSizeProblem(PixelSize(width: 1920, height: 1080)).contains("turned"))
    }

    @Test func aDuoFileOfTheOtherDisplaySaysWhichOne() {
        let problem = DeviceSpec.iPhoneDuoOuter.wrongSizeProblem(PixelSize(width: 2007, height: 2853))
        #expect(problem.contains(DeviceSpec.iPhoneDuoInner.name))
    }

    /// Board 115: what a device has is asked here, never with a check for
    /// iPhone in a view.
    @Test func whatEachDeviceHasIsInTheTable() {
        func devices(_ has: (DeviceSpec.Pieces) -> Bool) -> [DeviceSpec.Device] { DeviceSpec.all.filter { has($0.pieces) }.map(\.id) }
        #expect(devices(\.hasHeaderAndSearch) == [.iPhone, .iPhoneDuoOuter, .iPhoneDuoInner, .iPad])
        #expect(devices(\.showsCaptions) == [.iPhone, .iPad, .mac, .visionPro])
        #expect(devices(\.takesAppPreviews) == [.iPhone, .iPad, .mac, .visionPro, .appleTV])
        #expect(devices(\.recordsAppPreview) == [.iPhone, .iPad])
        #expect(devices { $0.captures == .finished } == [.watch])
        #expect(devices { $0.captures == .framed } == [.visionPro])
    }

    @Test func theNoteIsTheShapeWhereThereIsOne() {
        #expect(DeviceSpec.mac.note == "16:10")
        #expect(DeviceSpec.visionPro.note == "16:9")
    }

    /// README-DS §30's VoiceOver lines.
    @Test func voiceOverReadsTheSetsLineAsOneSentence() {
        #expect(DeviceSpec.mac.setLineLabel(size: DeviceSpec.mac.mainSize, count: 5)
            == "Mac set, 5 of 10 screenshots, 2880 by 1800 pixels, required")
        #expect(DeviceSpec.watch.setLineLabel(size: DeviceSpec.watch.mainSize, count: 5)
            == "Apple Watch set, 5 of 10 screenshots, 422 by 514 pixels, required, the same size in every language")
        #expect(DeviceSpec.visionPro.setLineLabel(size: DeviceSpec.visionPro.mainSize, count: 4)
            == "Apple Vision Pro set, 4 of 10 screenshots, 3840 by 2160 pixels, required")
        #expect(DeviceSpec.mac.setLineLabel(size: DeviceSpec.mac.mainSize, count: nil) == "Mac set, 2880 by 1800 pixels, required")
    }

    @Test func watchSizesPopoverStartsWithTheSizeInUse() {
        let rows = DeviceSpec.watch.sizeRows(appName: "Lumen", sizeInUse: PixelSize(width: 416, height: 496))
        #expect(rows.first?.title == "Lumen uses")
        #expect(rows.first?.value == "416 × 496 · Series 10, 11 and 12")
        #expect(rows.first?.isMain == true)
        #expect(rows.count == DeviceSpec.watch.acceptedSizes.count)
        #expect(!rows.dropFirst().contains { $0.value.hasPrefix("416 × 496") })
    }

    @Test func theDevicesLineNamesTheWatchSizeInUse() {
        let series7 = PixelSize(width: 396, height: 484)
        #expect(DeviceSpec.watch.shownSize(sizeInUse: series7) == series7)
        #expect(DeviceSpec.watch.shownSize(sizeInUse: nil) == DeviceSpec.watch.mainSize)
        #expect(DeviceSpec.watch.shownSize(sizeInUse: PixelSize(width: 100, height: 100)) == DeviceSpec.watch.mainSize)
        #expect(DeviceSpec.iPhone.shownSize(sizeInUse: PixelSize(width: 1290, height: 2796)) == DeviceSpec.iPhone.mainSize)
    }

    @Test func watchSizesPopoverWithoutASizeInUseIsTheTable() {
        #expect(DeviceSpec.watch.sizeRows(appName: "Lumen", sizeInUse: nil) == DeviceSpec.watch.sizeRows)
        #expect(DeviceSpec.iPhone.sizeRows(appName: "Lumen", sizeInUse: PixelSize(width: 422, height: 514)) == DeviceSpec.iPhone.sizeRows)
    }
}
