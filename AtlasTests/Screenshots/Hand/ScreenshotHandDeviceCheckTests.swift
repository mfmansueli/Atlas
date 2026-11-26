//
//  ScreenshotHandDeviceCheckTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Files added on the device in the menu are checked against its own
/// sizes (board 94): Add Files…, a drop and Replace… refuse a wrong size,
/// saying which sizes the device takes.
@Suite("ScreenshotHandFileCheck per device")
struct ScreenshotHandDeviceCheckTests {
    private func check(_ size: PixelSize, on device: DeviceSpec.Device) -> ScreenshotHandFileCheck {
        ScreenshotHandFileCheck(ScreenshotHandTestFiles.chosen("01.png", size: size), device: device)
    }

    @Test func eachDeviceTakesItsMainSize() {
        for device in DeviceSpec.Device.allCases {
            #expect(check(device.spec.mainSize, on: device) == .fits, "\(device)")
        }
    }

    @Test func iPhoneRefusesAnOlderIPhonesSize() {
        let size = PixelSize(width: 1179, height: 2556)
        let result = check(size, on: .iPhone)
        #expect(result == .wrongSize(size))
        #expect(result.problem(fileName: "01.png", device: .iPhone) == DeviceSpec.iPhone.wrongSizeProblem(size))
    }

    @Test func turnedSizesFitWhereTheDeviceTurns() {
        #expect(check(PixelSize(width: 2868, height: 1320), on: .iPhone) == .fits)
        #expect(check(PixelSize(width: 2752, height: 2064), on: .iPad) == .fits)
        #expect(check(PixelSize(width: 1800, height: 2880), on: .mac) == .wrongSize(PixelSize(width: 1800, height: 2880)))
    }

    @Test func visionProTakesOnlyItsSize() {
        #expect(check(PixelSize(width: 3840, height: 2160), on: .visionPro) == .fits)
        #expect(check(PixelSize(width: 2880, height: 1800), on: .visionPro) == .wrongSize(PixelSize(width: 2880, height: 1800)))
    }

    @Test func eachDuoDisplayTakesOnlyItsOwnSize() {
        let outer = PixelSize(width: 1398, height: 2034)
        let inner = PixelSize(width: 2007, height: 2853)
        #expect(check(outer, on: .iPhoneDuoOuter) == .fits)
        #expect(check(inner, on: .iPhoneDuoOuter) == .wrongSize(inner))
        #expect(check(inner, on: .iPhoneDuoInner) == .fits)
        #expect(check(outer, on: .iPhoneDuoInner) == .wrongSize(outer))
        // The set as a whole, as a folder imports it, takes both.
        #expect(ScreenshotHandFileCheck(ScreenshotHandTestFiles.chosen("01.png", size: outer), on: .iPhoneDuo) == .fits)
    }

    @Test func anUnreadableFileIsRefused() {
        let file = ScreenshotHandChosenFile(fileName: "notes.png", data: Data("not an image".utf8))
        #expect(ScreenshotHandFileCheck(file, device: .iPad) == .unreadable)
    }
}
#endif
