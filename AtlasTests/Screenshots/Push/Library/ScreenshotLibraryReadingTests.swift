//
//  ScreenshotLibraryReadingTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Reading iPhone Duo's screenshots from the App Asset Library: Apple's
/// groups for the device, each placement with its image, and the name that
/// carries the file's checksum.
@MainActor
@Suite("Screenshots in the App Asset Library")
struct ScreenshotLibraryReadingTests {
    private typealias Library = ScreenshotLibraryTestFixtures

    @Test func theDevicesGroupsComeFromAppleReferenceData() {
        let refData = Library.refData
        #expect(refData.placementGroups(for: "APP_SCREENSHOT", displayClass: "IPHONE_DUO") == [Library.group], "Not iMessage's")
        #expect(refData.placementGroups(for: "APP_PREVIEW", displayClass: "IPHONE_DUO").isEmpty)
        #expect(refData.placementGroups(for: "APP_SCREENSHOT", displayClass: "IPAD_13_DISPLAY").isEmpty)
        #expect(ScreenshotDisplayType.allCases.filter { $0.libraryDisplayClass != nil } == [.iPhoneDuo])
    }

    @Test func theNameCarriesTheFilesChecksum() {
        let checksum = ScreenshotPNG.checksum(Data("a".utf8))
        let name = ScreenshotLibraryName.name(locale: "zh-Hans", slot: 9, checksum: checksum, suffix: "7Q2K")
        #expect(name == "zh-Hans · Duo 10 · \(checksum) · 7Q2K")
        #expect(name.count <= 64)
        #expect(ScreenshotLibraryName.checksum(in: name) == checksum)
        #expect(ScreenshotLibraryName.checksum(in: "Menu screen (Fall 2026)") == nil)
        #expect(ScreenshotLibraryName.checksum(in: nil) == nil)
    }

    @Test func aPageOfPlacementsReadsAsASet() throws {
        let checksum = ScreenshotPNG.checksum(Data("a".utf8))
        let json = """
        {"data": [
          {"type": "appAssetLibraryPlacements", "id": "p1", "attributes": {"placementType": "APP_SCREENSHOT", "placementGroup": "\(Library.group)"},
           "relationships": {"image": {"data": {"type": "appAssetLibraryImages", "id": "i1"}}}},
          {"type": "appAssetLibraryPlacements", "id": "p2", "attributes": {"placementType": "APP_SCREENSHOT", "placementGroup": "\(Library.group)"},
           "relationships": {"image": {"data": {"type": "appAssetLibraryImages", "id": "i2"}}}},
          {"type": "appAssetLibraryPlacements", "id": "p3", "attributes": {"placementType": "APP_SCREENSHOT", "placementGroup": "IPHONE_LARGE"},
           "relationships": {"image": {"data": {"type": "appAssetLibraryImages", "id": "i1"}}}}
        ], "included": [
          {"type": "appAssetLibraryImages", "id": "i1", "attributes": {"fileName": "1.png", "referenceName": "de-DE · Duo 1 · \(checksum) · 7Q2K",
           "state": "APPROVED", "imageAsset": {"templateUrl": "https://example.com/{w}x{h}bb.{f}", "width": 2007, "height": 2853}}},
          {"type": "appAssetLibraryImages", "id": "i2", "attributes": {"fileName": "2.png", "referenceName": "Menu", "state": "UPLOAD_COMPLETE"}}
        ]}
        """
        let shots = try AssetLibraryRequests.placedScreenshots(in: Data(json.utf8), groups: [Library.group])
        #expect(shots.map(\.id) == ["p1", "p2"])
        #expect(shots[0].checksum == checksum)
        #expect(shots[0].pixelSize == PixelSize(width: 2007, height: 2853))
        #expect(shots[0].deliveryState?.isComplete == true)
        #expect(shots[0].placement == ScreenshotPlacement(imageID: "i1", group: Library.group))
        #expect(shots[1].checksum == nil)
        #expect(shots[1].missingImage == .stillProcessing)
    }

    @Test func theRequestsNameTheGroupAndTheOrder() {
        let path = AssetLibraryRequests.screenshotPlacementsPath(localizationID: "loc", groups: ["A_PROFILE", "B_PROFILE"])
        #expect(path.hasPrefix("/v1/appStoreVersionLocalizations/loc/placements?filter%5BplacementType%5D=APP_SCREENSHOT"))
        #expect(path.contains("filter%5BplacementGroup%5D=A_PROFILE%2CB_PROFILE"))
        #expect(path.contains("sort=placementGroupPosition"))
        let images = AssetLibraryRequests.screenshotImagesPath(libraryID: "lib", specIDs: ["duo"])
        #expect(images == "/v1/appAssetLibraries/lib/images?filter%5Bcategory%5D=APP_SCREENSHOTS_AND_PREVIEWS&filter%5BspecId%5D=duo&limit=1")
    }

    /// A page never lists the old set beside the library's.
    @Test func theLibrarysSetStandsForTheOldOne() {
        var live = LiveScreenshots(screenshotSets: [Library.oldSet(3), ScreenshotPushTestFixtures.liveSet(.arabic, count: 2)])
        live.useLibrarySets([Library.librarySet(2)])
        #expect(live.set(locale: "ar-SA", displayType: .iPhoneDuo)?.screenshots.map(\.id) == ["placed-0", "placed-1"])
        #expect(live.set(locale: "ar-SA", displayType: .iPhone)?.screenshots.count == 2)
        #expect(Library.oldSet(3).oldTypeScreenshots.count == 3)
        #expect(Library.librarySet(3).oldTypeScreenshots.isEmpty)
        #expect(ScreenshotPushTestFixtures.liveSet(.arabic, count: 2).oldTypeScreenshots.isEmpty, "The iPhone's sets stay sets")
    }

    @Test func movingAnOldSetCountsItsRequests() {
        let plan = Library.plan(live: Library.oldSet(4), slots: [0])
        let estimate = PushCostEstimate(groups: plan.groups)
        #expect(estimate.images == 4)
        #expect(estimate.deletes == 4)
    }
}
#endif
