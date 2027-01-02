//
//  VisionPlatformVersionTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Apple Vision Pro screenshots go in the app's visionOS version. When
/// that's the version open (an app only for Apple Vision Pro), its own
/// localizations take them; beside an iOS or macOS version, the visionOS
/// one's are read apart.
@MainActor
@Suite("Apple Vision Pro · visionOS version")
struct VisionPlatformVersionTests {
    private typealias Fixtures = ScreenshotPushTestFixtures

    private static let vision = version("vision-14", platform: "VISION_OS")
    private static let iOS = version("ios-14", platform: "IOS")
    private static let mac = version("mac-14", platform: "MAC_OS")

    private static func version(_ id: String, _ string: String = "1.4", platform: String, editable: Bool = true) -> StorePageVersion {
        StorePageVersion(
            id: id,
            listingVersion: ListingVersion(string, state: editable ? .prepareForSubmission : .readyForDistribution),
            platform: platform,
            createdDate: StudioDebugRuns.date(day: 2, month: 10)
        )
    }

    /// Every sample language's localization on a version: "vision-14-de-DE".
    private static func localizations(_ versionID: String) -> [StoreLocale: String] {
        var localizations: [StoreLocale: String] = [:]
        for code in ScreenshotsSampleData.scope {
            if let locale = StoreLocaleCatalog.locale(code: code) { localizations[locale] = "\(versionID)-\(code)" }
        }
        return localizations
    }

    private static func content(open: StorePageVersion, beside others: [StorePageVersion] = []) -> StorePageContent {
        var content = SampleStorePageContent.lumen(versionID: nil)
        content.version = open
        content.versions = [open] + others
        content.ids.versionLocalizations = localizations(open.id)
        return content
    }

    /// The context as the section and the push read it, and the other
    /// versions it asked for.
    private static func read(_ content: StorePageContent) async -> (context: ScreenshotsContext, asked: [String]) {
        var context = ScreenshotsContext(content: content)
        var asked: [String] = []
        await context.readPlatformLocalizations(in: content) { id in
            asked.append(id)
            var other = content
            other.ids.versionLocalizations = localizations(id)
            return other
        }
        return (context, asked)
    }

    /// Lumen with captures of its Apple Vision Pro windows only.
    private static var visionDocument: ScreenshotsDocument {
        var document = SampleEveryDevice.document
        document.captures = CaptureIndex(captures: document.captures.captures.filter { $0.displayType == .visionPro })
        return document
    }

    private static let liveVision = Fixtures.liveSet(.englishUS, display: .visionPro, count: 3)

    // MARK: - Localizations

    @Test func aVisionOSOnlyAppTakesItsOwnLocalizations() async throws {
        let german = try #require(StoreLocaleCatalog.locale(code: "de-DE"))
        let (context, asked) = await Self.read(Self.content(open: Self.vision))
        #expect(asked.isEmpty, "The open version's localizations are already there")
        #expect(context.isVisionVersion)
        #expect(context.followsVersion(.visionPro))
        #expect(context.visionLocalizations.isEmpty)
        #expect(context.localizationID(for: german, displayType: .visionPro) == "vision-14-de-DE")
        #expect(context.editBlock(for: .visionPro) == nil)
    }

    /// Nothing is read from the next version while the live one is open:
    /// its sets would be taken for the live one's.
    @Test func theLiveVisionOSVersionOpenKeepsItsOwn() async throws {
        let german = try #require(StoreLocaleCatalog.locale(code: "de-DE"))
        let live = Self.version("vision-13", "1.3", platform: "VISION_OS", editable: false)
        let (context, asked) = await Self.read(Self.content(open: live, beside: [Self.vision]))
        #expect(asked.isEmpty)
        #expect(context.localizationID(for: german, displayType: .visionPro) == "vision-13-de-DE")
    }

    @Test func besideIOSTheVisionOSVersionsAreRead() async throws {
        let german = try #require(StoreLocaleCatalog.locale(code: "de-DE"))
        let (context, asked) = await Self.read(Self.content(open: Self.iOS, beside: [Self.vision]))
        #expect(asked == ["vision-14"])
        #expect(!context.isVisionVersion)
        #expect(context.localizationID(for: german, displayType: .visionPro) == "vision-14-de-DE")
        #expect(context.localizationID(for: german, displayType: .iPhone) == "ios-14-de-DE")
    }

    @Test func withTheVisionOSVersionOpenIOSChangesNothing() async throws {
        let german = try #require(StoreLocaleCatalog.locale(code: "de-DE"))
        let (context, asked) = await Self.read(Self.content(open: Self.vision, beside: [Self.iOS]))
        #expect(asked.isEmpty)
        #expect(context.localizationID(for: german, displayType: .visionPro) == "vision-14-de-DE")
    }

    /// No iOS version: whichever is open, the other one is read.
    @Test func besideMacEachKeepsItsOwn() async throws {
        let german = try #require(StoreLocaleCatalog.locale(code: "de-DE"))
        let visionOpen = await Self.read(Self.content(open: Self.vision, beside: [Self.mac]))
        let macOpen = await Self.read(Self.content(open: Self.mac, beside: [Self.vision]))
        #expect(visionOpen.asked == ["mac-14"])
        #expect(macOpen.asked == ["vision-14"])
        for context in [visionOpen.context, macOpen.context] {
            #expect(context.localizationID(for: german, displayType: .visionPro) == "vision-14-de-DE")
            #expect(context.localizationID(for: german, displayType: .mac) == "mac-14-de-DE")
        }
    }

    // MARK: - Several platforms

    /// "Version 1.4" in Review & Push, not "Version 1.4 · visionOS".
    @Test func aVisionOSOnlyAppHasOnePlatform() {
        let context = ScreenshotsContext(content: Self.content(open: Self.vision))
        #expect(context.hasVisionVersion)
        #expect(!context.hasSeveralPlatforms)
        let next = NewAppVersion(versionString: "1.4", platform: "VISION_OS")
        let change = NewAppVersionChangeBuilder(appID: Fixtures.app.id).change(for: next, showsPlatform: context.hasSeveralPlatforms)
        #expect(change.title == "Version 1.4")
    }

    @Test func anotherPlatformBesideItCounts() {
        #expect(ScreenshotsContext(content: Self.content(open: Self.iOS, beside: [Self.vision])).hasSeveralPlatforms)
        #expect(ScreenshotsContext(content: Self.content(open: Self.vision, beside: [Self.mac])).hasSeveralPlatforms)
        #expect(ScreenshotsContext(content: Self.content(open: Self.mac, beside: [Self.vision])).hasSeveralPlatforms)
        #expect(!ScreenshotsContext(content: Self.content(open: Self.iOS)).hasSeveralPlatforms)
        #expect(!ScreenshotsContext(content: Self.content(open: Self.mac)).hasSeveralPlatforms)
    }

    // MARK: - The template's push

    @Test func aVisionOSOnlyAppPushesItsTemplateSets() async {
        let (context, _) = await Self.read(Self.content(open: Self.vision))
        let plan = ScreenshotPushPlanner().plan(Fixtures.input(document: Self.visionDocument, live: LiveScreenshots(), context: context))
        #expect(plan.blockedReason == nil)
        #expect(plan.missingLocalizations.isEmpty)
        #expect(plan.groups.count == ScreenshotsSampleData.scope.count)
        #expect(plan.groups.allSatisfy { $0.displayType == .visionPro && $0.localizationID == "vision-14-\($0.locale.code)" })

        let transport = FakeScreenshotUploadTransport()
        let run = await Fixtures.push([plan], environment: Fixtures.environment(transport))
        #expect(run.doneCount == run.totalCount)
        let created = Set(transport.log.filter { $0.hasPrefix("create-set") })
        #expect(created == Set(ScreenshotsSampleData.scope.map { "create-set APP_APPLE_VISION_PRO vision-14-\($0)" }))
    }

    /// The version open is on the App Store: the images start the next
    /// visionOS one.
    @Test func aLiveVisionOSOnlyAppStartsItsNextVersion() async {
        let live = Self.version("vision-13", "1.3", platform: "VISION_OS", editable: false)
        let (context, _) = await Self.read(Self.content(open: live))
        let plan = ScreenshotPushPlanner().plan(Fixtures.input(document: Self.visionDocument, live: LiveScreenshots(), context: context))
        #expect(plan.nextVersion == NewAppVersion(versionString: "1.4", platform: "VISION_OS"))
        #expect(plan.missingLocalizations.isEmpty)
        #expect(plan.groups.count == ScreenshotsSampleData.scope.count)
        #expect(plan.groups.allSatisfy { $0.waitsForVersion && $0.waitsForPage == nil })
    }

    /// An app with both pushes to the visionOS version, whichever is open.
    @Test(arguments: [true, false])
    func besideIOSSetsGoToTheVisionOSVersion(visionIsOpen: Bool) async {
        let content = visionIsOpen ? Self.content(open: Self.vision, beside: [Self.iOS]) : Self.content(open: Self.iOS, beside: [Self.vision])
        let (context, _) = await Self.read(content)
        let plan = ScreenshotPushPlanner().plan(Fixtures.input(document: Self.visionDocument, live: LiveScreenshots(), context: context))
        #expect(plan.groups.count == ScreenshotsSampleData.scope.count)
        #expect(plan.groups.allSatisfy { $0.displayType == .visionPro && $0.localizationID == "vision-14-\($0.locale.code)" })
    }

    // MARK: - Sets made by hand

    /// English's Apple Vision Pro set, changed by hand in a visionOS-only
    /// app.
    private func handGroup(_ change: (inout ScreenshotHandSet) -> Void) async throws -> ScreenshotPlanGroup {
        let live = LiveScreenshots(screenshotSets: [Self.liveVision])
        var document = ScreenshotsSampleDocuments.standard
        var set = document.handSetOrStart(locale: "en-US", displayType: .visionPro, live: live)
        change(&set)
        document.setHandSet(set, locale: "en-US", displayType: .visionPro)
        let (context, _) = await Self.read(Self.content(open: Self.vision))
        let plan = ScreenshotPushPlanner().plan(Fixtures.input(document: document, live: live, context: context))
        #expect(!plan.missingLocalizations.contains { $0.cell.displayType == .visionPro })
        let group = try #require(plan.groups.first { $0.displayType == .visionPro })
        #expect(group.isHand)
        #expect(group.localizationID == "vision-14-en-US")
        return group
    }

    @Test func aFileAddedByHandUploads() async throws {
        let file = ScreenshotHandTestFiles.file("window", size: ScreenshotDisplayType.visionPro.defaultPixelSize)
        let group = try await handGroup { $0.add([file]) }
        #expect(group.items.map(\.content) == [.file(file)])
        #expect(group.items.first?.cell.slot == 3)
        #expect(group.liveSet == Self.liveVision)
    }

    @Test func aDeleteByHandGoes() async throws {
        let group = try await handGroup { $0.delete(position: 2) }
        #expect(group.items.map(\.content) == [.delete])
        #expect(group.items.first?.old?.id == "live-en-US-2")
    }

    @Test func aNewOrderByHandGoes() async throws {
        let group = try await handGroup { set in set.swap(set.slots[0].id, set.slots[1].id) }
        #expect(group.items.map(\.content) == [.reorder])
        #expect(group.items.first?.handOrder == ["live-en-US-1", "live-en-US-0", "live-en-US-2"])
    }

    // MARK: - What's live

    @Test func aVisionOSOnlyAppsLiveSetsAreReadOnce() async throws {
        let services = StudioTestServices(document: ScreenshotsSampleDocuments.standard)
        var reads: [[StoreLocale: String]] = []
        services.liveForLocalizations = { localizations in
            reads.append(localizations)
            return LiveScreenshots(screenshotSets: [Self.liveVision])
        }
        let (context, _) = await Self.read(Self.content(open: Self.vision))
        let live = try await services.liveScreenshots(for: Fixtures.app, context: context)
        #expect(reads == [Self.localizations("vision-14")])
        #expect(live.screenshotSets == [Self.liveVision])

        // They show on the page, under Apple Vision Pro.
        let model = ScreenshotsViewModel(app: Fixtures.app, services: services, context: context)
        await model.load()
        model.renderQueue.cancel()
        #expect(reads.count == 2, "The page reads them once too")
        #expect(model.pageDevices.contains(.visionPro))
        #expect(model.deviceCount(locale: "en-US", device: .visionPro) == 3)
        #expect(model.handPageItems(locale: "en-US", displayType: .visionPro).compactMap(\.cell.live?.id) == Self.liveVision.screenshots.map(\.id))
    }

    @Test func besideIOSEachVersionsSetsAreReadOnce() async throws {
        let services = StudioTestServices()
        let phone = Fixtures.liveSet(.englishUS, display: .iPhone, count: 5)
        var reads: [[StoreLocale: String]] = []
        services.liveForLocalizations = { localizations in
            reads.append(localizations)
            return LiveScreenshots(screenshotSets: [localizations == Self.localizations("vision-14") ? Self.liveVision : phone])
        }
        let (context, _) = await Self.read(Self.content(open: Self.iOS, beside: [Self.vision]))
        let live = try await services.liveScreenshots(for: Fixtures.app, context: context)
        #expect(reads == [Self.localizations("ios-14"), Self.localizations("vision-14")])
        #expect(live.screenshotSets == [phone, Self.liveVision])
    }
}
#endif
