//
//  OnlyDevicePiecesTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Board 115: an app without an iPhone or iPad version has no Header and
/// Search, no tabs and no device menu; what's offered follows the device's
/// row in the table.
@MainActor
@Suite("Only-device pieces")
struct OnlyDevicePiecesTests {
    @Test(arguments: [AppScreenshotFamily.mac, .vision, .watch])
    func thePageIsAlwaysItsScreenshots(family: AppScreenshotFamily) async {
        let model = await FamilyTestFixtures.viewModel(family)
        #expect(!model.hasHeaderAndSearch)
        #expect(model.pageDevices == [family.mainDevice])
        model.viewState.kind = .headerAndSearch
        #expect(model.pageKind == .screenshots)
    }

    @Test func anIPhoneAppKeepsHeaderAndSearch() async {
        let model = await FamilyTestFixtures.viewModel(.iOS)
        #expect(model.hasHeaderAndSearch)
        model.viewState.kind = .headerAndSearch
        #expect(model.pageKind == .headerAndSearch)
        #expect(!model.usesDeviceCaptures)
    }

    @Test func appleWatchHasNoTemplateAndNoCaptions() async {
        let watch = await FamilyTestFixtures.viewModel(.watch)
        #expect(watch.pageTabs == [.captures])
        let mac = await FamilyTestFixtures.viewModel(.mac)
        #expect(mac.pageTabs == [.sets, .template, .captions, .captures])
        let vision = await FamilyTestFixtures.viewModel(.vision)
        #expect(vision.pageTabs == [.sets, .template, .captions, .captures])
    }

    @Test(arguments: [(AppScreenshotFamily.mac, false), (.vision, true), (.watch, true)])
    func importingCapturesHasItsOwnPageWhereTheyreUsedAnotherWay(family: AppScreenshotFamily, isOwn: Bool) async {
        let model = await FamilyTestFixtures.viewModel(family)
        model.tab = .captures
        #expect(model.usesDeviceCaptures == isOwn)
        #expect(model.showsDeviceCaptures == isOwn)
        #expect(model.capturesStatus == (isOwn ? "No captures yet" : nil))
        model.showsLanguagePage = true
        #expect(model.capturesStatus == nil)
    }
}
#endif
