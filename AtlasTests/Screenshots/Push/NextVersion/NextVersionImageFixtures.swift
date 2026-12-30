//
//  NextVersionImageFixtures.swift
//  AtlasTests
//

#if DEBUG
import Foundation
@testable import Atlas

/// Sets planned on the live 1.3 for 1.4, which the push creates, and what
/// App Store Connect copies into it.
@MainActor
enum NextVersionImageFixtures {
    private typealias Fixtures = ScreenshotPushTestFixtures

    static let version = NewAppVersion(versionString: "1.4", platform: "IOS")

    /// The live set of `count` as the new version has it: other IDs, the
    /// same files.
    static func copy(of locale: StoreLocale = .german, count: Int) -> LiveScreenshotSet {
        var set = Fixtures.liveSet(locale, count: count)
        set.id = "copy-set"
        set.screenshots = set.screenshots.enumerated().map { index, shot in
            var shot = shot
            shot.id = "copy-\(index)"
            return shot
        }
        return set
    }

    static func target(_ set: LiveScreenshotSet?) -> ScreenshotSetMove.Target {
        ScreenshotSetMove.Target(localizations: [.german: "new-loc-de"], live: LiveScreenshots(screenshotSets: set.map { [$0] } ?? []))
    }

    /// German's iPhone set with `slots` replaced, waiting for 1.4.
    static func group(live count: Int, slots: [Int]) -> ScreenshotPlanGroup {
        var group = Fixtures.group(.german, live: count > 0 ? Fixtures.liveSet(.german, count: count) : nil, slots: slots)
        group.waitsForVersion = true
        return group
    }

    static func plan(_ group: ScreenshotPlanGroup) -> ScreenshotPushPlan {
        var plan = Fixtures.plan([group], version: ScreenshotsTestFixtures.liveVersion)
        plan.nextVersion = version
        return plan
    }

    /// A push whose 1.4 was made (`isNew`) or found, with `targets` read
    /// from it one after the other.
    static func environment(
        _ transport: FakeScreenshotUploadTransport, isNew: Bool = true, targets: [ScreenshotSetMove.Target]
    ) -> ScreenshotPushEnvironment {
        var environment = Fixtures.environment(transport)
        environment.versionPacing = .immediate
        environment.nextVersion = { _, version in MadeAppStoreVersion(id: "ver14", versionString: version.versionString, isNew: isNew) }
        var reads = 0
        environment.versionSets = { _, _ in
            defer { reads += 1 }
            return targets[min(reads, targets.count - 1)]
        }
        return environment
    }
}
#endif
