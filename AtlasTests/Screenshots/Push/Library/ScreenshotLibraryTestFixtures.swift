//
//  ScreenshotLibraryTestFixtures.swift
//  AtlasTests
//

#if DEBUG
import Foundation
@testable import Atlas

/// iPhone Duo in a simulated App Asset Library: reference data with a group
/// for the device, sets of the old type and of the new, and an environment
/// with both the old endpoints and the library.
@MainActor
enum ScreenshotLibraryTestFixtures {
    typealias Fixtures = ScreenshotPushTestFixtures

    nonisolated static let group = "IPHONE_DUO_PROFILE"
    nonisolated static let size = ScreenshotDisplayType.iPhoneDuo.portraitPixelSize

    /// What `GET /v1/appAssetLibraryRefData` says of iPhone Duo, shaped like
    /// Apple's documentation; the group's real name is only known at runtime.
    nonisolated static let refDataJSON = """
    {"data": [{"type": "appAssetLibraryRefData", "id": "1", "attributes": {
      "features": [{"featureId": "APP_STORE_VERSIONS", "placementPolicies": [
        {"placementType": "APP_SCREENSHOT", "groupLimits": [{"groupIds": ["\(group)", "IPHONE_LARGE"], "maxCount": 10}]}
      ]}],
      "placementProfileGroups": [
        {"placementProfileGroupId": "IPHONE_LARGE", "platform": "IPHONE_APP_STORE", "displayClassId": "IPHONE_DYNAMIC_ISLAND_LARGE_DISPLAY"},
        {"placementProfileGroupId": "\(group)", "platform": "IPHONE_APP_STORE", "displayClassId": "IPHONE_DUO"},
        {"placementProfileGroupId": "IMESSAGE_DUO", "platform": "IMESSAGE_APP_STORE", "displayClassId": "IPHONE_DUO"}
      ],
      "imageSpecs": [
        {"specId": "duo", "dimensions": {"minWidth": \(size.width), "maxWidth": \(size.width), "minHeight": \(size.height), "maxHeight": \(size.height)}},
        {"specId": "large", "dimensions": {"minWidth": 1320, "maxWidth": 1320, "minHeight": 2868, "maxHeight": 2868}}
      ],
      "placementTypes": [
        {"placementTypeId": "APP_SCREENSHOT", "specMappings": [
          {"placementGroupId": "IPHONE_LARGE", "specs": ["large"]}, {"placementGroupId": "\(group)", "specs": ["duo"]}
        ]},
        {"placementTypeId": "IMESSAGE_APP_SCREENSHOT", "specMappings": [{"placementGroupId": "IMESSAGE_DUO", "specs": ["duo"]}]}
      ]
    }}]}
    """

    nonisolated static var refData: AssetLibraryRefData {
        (try? AssetLibraryRefData(json: Data(refDataJSON.utf8))) ?? AssetLibraryRefData()
    }

    static func library(_ script: FakeAssetLibrary.Script = .init(), placed count: Int = 0) -> FakeAssetLibrary {
        var script = script
        script.refData = refData
        return FakeAssetLibrary(script, placements: ["loc-ar-SA": (0..<count).map(placement)])
    }

    /// Arabic's set of the old type, with `count` screenshots.
    static func oldSet(_ count: Int) -> LiveScreenshotSet {
        var set = Fixtures.liveSet(.arabic, display: .iPhoneDuo, count: count)
        set.screenshots = set.screenshots.map { shot in
            var shot = shot
            shot.pixelSize = size
            shot.imageURLTemplate = "https://example.com/\(shot.id)/{w}x{h}bb.{f}"
            return shot
        }
        return set
    }

    /// The same set in the library: `placed-0`, `placed-1`, …
    static func librarySet(_ count: Int) -> LiveScreenshotSet {
        var set = oldSet(count)
        set.id = LiveScreenshotSet.libraryID("loc-ar-SA")
        set.screenshots = set.screenshots.enumerated().map { index, shot in
            var shot = shot
            shot.id = "placed-\(index)"
            shot.placement = ScreenshotPlacement(imageID: "image-old-\(index)", group: group)
            return shot
        }
        return set
    }

    static func plan(live: LiveScreenshotSet?, slots: [Int]) -> ScreenshotPushPlan {
        Fixtures.plan([Fixtures.group(.arabic, display: .iPhoneDuo, live: live, slots: slots)])
    }

    static func environment(_ transport: FakeScreenshotUploadTransport, library: FakeAssetLibrary) -> ScreenshotPushEnvironment {
        var environment = Fixtures.environment(transport)
        environment.library = library
        return environment
    }

    private static func placement(_ index: Int) -> AssetLibraryPlacement {
        AssetLibraryPlacement(
            id: "placed-\(index)", placementType: ScreenshotPlacement.type, placementGroup: group, state: "PARENT_PREPARE_FOR_SUBMISSION",
            asset: AssetLibraryAsset(id: "image-old-\(index)", media: .image)
        )
    }
}
#endif
