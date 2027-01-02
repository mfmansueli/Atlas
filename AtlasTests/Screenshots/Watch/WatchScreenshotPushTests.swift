//
//  WatchScreenshotPushTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Apple Watch screenshots go in the set of their own size, and a live set
/// of another size is neither deleted nor replaced.
@MainActor
@Suite("Apple Watch screenshots · push")
struct WatchScreenshotPushTests {
    private typealias Fixtures = ScreenshotPushTestFixtures
    private typealias Files = ScreenshotHandTestFiles

    private static let series7 = PixelSize(width: 396, height: 484)
    private static let series10 = PixelSize(width: 416, height: 496)

    /// A live set of three screenshots in German.
    private static func liveSet(_ type: WatchScreenshotType) -> LiveScreenshotSet {
        LiveScreenshotSet(
            id: "set-\(type.rawValue)", locale: "de-DE", displayType: .watch,
            screenshots: (0..<3).map {
                LiveScreenshot(id: "\(type.rawValue)-\($0)", fileName: "w\($0).png", checksum: "\(type.rawValue)-sum-\($0)", pixelSize: type.sizes.first)
            },
            watchType: type
        )
    }

    private func group(live: LiveScreenshots, _ change: (inout ScreenshotHandSet) -> Void) throws -> ScreenshotPlanGroup {
        var document = ScreenshotsSampleDocuments.standard
        var set = document.handSetOrStart(locale: "de-DE", displayType: .watch, live: live)
        change(&set)
        document.setHandSet(set, locale: "de-DE", displayType: .watch)
        let plan = ScreenshotPushPlanner().plan(Fixtures.input(document: document, live: live))
        return try #require(plan.groups.first { $0.displayType == .watch })
    }

    // MARK: - Planning

    @Test func aFileGoesInTheSetOfItsSize() throws {
        let group = try group(live: LiveScreenshots()) { $0.add([Files.file("a", size: Self.series10)]) }
        #expect(group.watchType == .series10)
        #expect(group.liveSet == nil)
        #expect(group.items.map(\.content) == [.file(Files.file("a", size: Self.series10))])
    }

    @Test func aSetOfAnotherSizeIsReplacedInPlace() throws {
        let live = LiveScreenshots(screenshotSets: [Self.liveSet(.series7)])
        let group = try group(live: live) { $0.replace(position: 1, with: Files.file("a", size: Self.series7)) }
        #expect(group.watchType == .series7)
        #expect(group.liveSet?.id == "set-APP_WATCH_SERIES_7")
        #expect(group.items.filter { $0.content == .delete }.compactMap(\.old?.id) == ["APP_WATCH_SERIES_7-1"])
    }

    @Test func aLiveSetOfAnotherSizeIsLeftAlone() throws {
        let live = LiveScreenshots(screenshotSets: [Self.liveSet(.series7)])
        let group = try group(live: live) { set in
            set.slots = []
            set.add([Files.file("a", size: PixelSize(width: 422, height: 514))])
        }
        #expect(group.watchType == .ultra)
        #expect(group.liveSet == nil)
        #expect(group.deleteCount == 0)
    }

    /// A set changed by hand while Atlas didn't read this size: nobody asked
    /// to delete what it never listed.
    @Test func screenshotsTheSetNeverListedStay() throws {
        let live = LiveScreenshots(screenshotSets: [Self.liveSet(.series7)])
        let group = try group(live: live) { set in
            set.slots = []
            set.add([Files.file("a", size: Self.series7)])
        }
        #expect(group.liveSet?.id == "set-APP_WATCH_SERIES_7")
        #expect(group.deleteCount == 0)
    }

    @Test func theTemplatesScreenshotsDontReplaceAnotherSize() throws {
        let live = LiveScreenshots(screenshotSets: [Self.liveSet(.series7)])
        let plan = ScreenshotPushPlanner().plan(Fixtures.input(document: SampleEveryDevice.document, live: live))
        let group = try #require(plan.groups.first { $0.displayType == .watch && $0.locale.code == "de-DE" })
        #expect(group.watchType == .ultra)
        #expect(group.liveSet == nil)
        #expect(group.items.allSatisfy { $0.old == nil })
    }

    @Test func otherDevicesHaveNoWatchType() {
        let plan = ScreenshotPushPlanner().plan(Fixtures.input())
        #expect(!plan.groups.isEmpty)
        #expect(plan.groups.allSatisfy { $0.watchType == nil })
    }

    // MARK: - Sending

    private func run(_ script: FakeScreenshotUploadTransport.Script = .init()) async -> (ScreenshotPushRun, FakeScreenshotUploadTransport) {
        let transport = FakeScreenshotUploadTransport(script)
        var group = Fixtures.group(.german, display: .watch, live: nil, slots: [0])
        group.watchType = .series10
        return await (Fixtures.push([Fixtures.plan([group])], environment: Fixtures.environment(transport)), transport)
    }

    @Test func theSetIsMadeWithItsSizesType() async {
        let (run, transport) = await run()
        #expect(run.doneCount == 1)
        #expect(transport.log.first == "create-set APP_WATCH_SERIES_10 loc-de-DE")
    }

    @Test func aSetThatIsThereIsFoundByItsSizesType() async {
        let (run, transport) = await run(.init(existingSets: ["APP_WATCH_SERIES_10 loc-de-DE": ("set-there", 0)]))
        #expect(run.doneCount == 1)
        #expect(transport.log.contains("find-set APP_WATCH_SERIES_10 loc-de-DE"))
        #expect(transport.log.contains { $0.hasPrefix("reserve") && $0.hasSuffix("set-there") })
    }

    @Test func theRequestsNameTheType() throws {
        let request = ScreenshotUploadRequests.createSet(displayType: .watch, watchType: .series4, localizationID: "loc")
        let body = try #require(request.body.flatMap { String(data: $0, encoding: .utf8) })
        #expect(body.contains("APP_WATCH_SERIES_4"))
        #expect(ScreenshotUploadRequests.setsPath(localizationID: "loc", displayType: .watch, watchType: .series3).contains("APP_WATCH_SERIES_3"))
        #expect(ScreenshotUploadRequests.setsPath(localizationID: "loc", displayType: .watch).contains("APP_WATCH_ULTRA"))
    }
}
#endif
