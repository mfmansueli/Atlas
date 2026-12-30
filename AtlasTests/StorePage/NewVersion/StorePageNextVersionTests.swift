//
//  StorePageNextVersionTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The Store Page with both versions: which tab shows, writing the next
/// version without asking App Store Connect for anything, and what each tab
/// lets change.
@MainActor
@Suite("Store Page next version")
struct StorePageNextVersionTests {
    private typealias Fixtures = StorePageContentFixtures

    private let queue = ChangeQueue()
    private let creationID = "appStoreVersion.app1.IOS"

    private func makeModel(_ services: FakeStorePageServices, versions: StoreVersionStore? = nil) async -> StorePageViewModel {
        let model = StorePageViewModel(app: Fixtures.app, services: services, queue: queue, versions: versions)
        await model.load()
        return model
    }

    private var liveOnly: FakeStorePageServices { FakeStorePageServices(contents: [Fixtures.liveOnly]) }

    /// 2.0 in `state` over the live 1.9.
    private func services(_ state: ListingVersionState) -> FakeStorePageServices {
        let pages = StoreVersionFixtures.pages(state)
        return FakeStorePageServices(contents: [pages.next, pages.live].compactMap(\.self))
    }

    // MARK: - Tabs

    @Test func bothVersionsAreReadAtOnce() async {
        let services = services(.prepareForSubmission)
        let model = await makeModel(services)
        #expect(model.tab == .next)
        #expect(model.content?.version.id == "v2")
        let requests = services.contentRequests.count

        model.tab = .live
        #expect(model.content?.version.id == "v19")
        #expect(model.value(.name, in: .german) == "Lumen: Tagebuch")
        model.tab = .next
        #expect(model.content?.version.id == "v2")
        #expect(services.contentRequests.count == requests)
    }

    @Test func theTabStaysWhileThePersonDoesAndIsDecidedAgainOnComingBack() async {
        let model = await makeModel(services(.prepareForSubmission))
        model.tab = .live
        await model.load()
        #expect(model.tab == .live)
        model.queueDidChange()
        #expect(model.tab == .live)
        model.pageDidOpen()
        #expect(model.tab == .next)
    }

    @Test func aFirstVersionHasOnlyItself() async {
        var content = Fixtures.editable
        content.version = StorePageVersion(id: "v2", listingVersion: StorePageFixtures.firstVersion, platform: "IOS")
        content.versions = [content.version]
        let model = await makeModel(FakeStorePageServices(contents: [content]))
        #expect(model.context?.showsTabs == false)
        #expect(model.live == nil)
        model.tab = .live
        #expect(model.tab == .next)
        #expect(model.content?.version.versionString == "1.0")
        #expect(model.liveText(.name, in: .englishUS) == nil)
    }

    /// When it goes out, its tab empties: the page shows what's out.
    @Test func aVersionThatGoesOutShowsOnTheAppStore() async {
        let services = services(.pendingDeveloperRelease)
        let model = await makeModel(services)
        #expect(model.tab == .next)
        let out = StorePageVersion(id: "v2", listingVersion: ListingVersion("2.0", state: .readyForDistribution), platform: "IOS")
        var content = Fixtures.editable
        content.version = out
        content.versions = [out]
        services.contents = ["v2": content]
        await model.load()
        #expect(model.tab == .live)
        #expect(model.context?.liveNumber == "2.0")
        #expect(model.context?.nextNumber == "2.1")
    }

    // MARK: - Writing it

    /// Edit for 1.10: no request, no row, What's New empty.
    @Test func startingItAsksForNothing() async {
        let services = liveOnly
        let model = await makeModel(services)
        #expect(model.tab == .live)
        let requests = services.contentRequests.count

        model.startNextVersion()
        #expect(model.tab == .next)
        #expect(model.context?.stage == .writing)
        #expect(services.contentRequests.count == requests)
        #expect(queue.changes.isEmpty)
        #expect(model.isVersionEditable)
        #expect(model.value(.description, in: .englishUS) == StorePageFixtures.englishTexts[.description])
        #expect(model.value(.whatsNew, in: .englishUS).isEmpty)
        #expect(model.liveText(.whatsNew, in: .englishUS) == "Weekly Reflections and bug fixes.")
        #expect(model.nextChangeCount == 0)
    }

    @Test func theFirstEditBringsItsCreationAndTheLastTakesItAway() async throws {
        let model = await makeModel(liveOnly)
        // Without Edit for 1.10 first: writing starts it.
        model.tab = .next
        model.edit(.subtitle, in: .englishUS, to: "Reflect every week")
        #expect(model.context?.stage == .writing)
        #expect(queue.changes.map(\.id).first == creationID)
        let text = try #require(queue.changes.last)
        #expect(text.dependsOn == creationID)
        #expect(text.requests.first?.path == "/v1/appInfoLocalizations/{queuedVersion:IOS:1.10:appInfoLocalization:en-US}")
        #expect(model.nextChangeCount == 1)

        model.edit(.subtitle, in: .englishUS, to: "Private notes, gentle prompts")
        #expect(queue.changes.isEmpty)
        #expect(model.context?.stage == .writing)
    }

    /// Only what differs is kept, so a text nobody changed follows the App
    /// Store's.
    @Test func untouchedTextsFollowTheAppStore() async {
        let services = liveOnly
        let model = await makeModel(services)
        model.startNextVersion()
        model.edit(.subtitle, in: .englishUS, to: "Reflect every week")
        var changed = Fixtures.liveOnly
        changed.texts[.englishUS]?[.promotionalText] = "Something new on the App Store."
        services.contents["v19"] = changed
        await model.load()
        #expect(model.value(.promotionalText, in: .englishUS) == "Something new on the App Store.")
        #expect(model.value(.subtitle, in: .englishUS) == "Reflect every week")
        #expect(model.nextChangeCount == 1)
    }

    @Test func anotherNumberKeepsWhatsWritten() async {
        let model = await makeModel(liveOnly)
        model.startNextVersion()
        model.edit(.whatsNew, in: .englishUS, to: "Weekly reviews.")
        #expect(model.changeNextNumber(to: "2.0") == nil)
        #expect(model.context?.nextNumber == "2.0")
        #expect(model.value(.whatsNew, in: .englishUS) == "Weekly reviews.")
        #expect(model.changeNextNumber(to: "1.0") == .notHigher(latest: "1.9"))
        #expect(model.context?.nextNumber == "2.0")
    }

    @Test func givingItUpGoesBackToTheAppStore() async {
        let model = await makeModel(liveOnly)
        model.startNextVersion()
        model.edit(.whatsNew, in: .englishUS, to: "Weekly reviews.")
        model.discardNextVersion()
        #expect(queue.changes.isEmpty)
        #expect(model.tab == .live)
        #expect(model.context?.stage == .notStarted)
    }

    /// Someone made 2.0 in App Store Connect: its number and its IDs win,
    /// and what was written is in it.
    @Test func appStoreConnectsVersionTakesOver() async {
        let services = liveOnly
        let model = await makeModel(services)
        model.startNextVersion()
        model.edit(.subtitle, in: .englishUS, to: "Reflect every week")
        services.contents = ["v2": Fixtures.editable, "v19": Fixtures.live]
        services.defaultVersionID = "v2"
        await model.load()
        #expect(model.context?.nextNumber == "2.0")
        #expect(model.next?.queued == nil)
        #expect(model.nextValue(.subtitle, in: .englishUS) == "Reflect every week")
        #expect(queue.changes.map(\.id) == [Fixtures.changeID(.englishUS, .subtitle)])
    }

    // MARK: - While Apple has it

    @Test func whileAppleHasItItsTextsAreToRead() async {
        let model = await makeModel(services(.inReview))
        #expect(model.tab == .next)
        #expect(!model.isVersionEditable)
        #expect(ListingField.allCases.allSatisfy { !model.canEdit($0, in: .englishUS) })
        model.edit(.description, in: .englishUS, to: "New")
        #expect(queue.changes.isEmpty)
        #expect(!model.canCreateVersion)
        // What people see still takes a new Promotional Text.
        model.tab = .live
        #expect(ListingField.allCases.filter { model.canEdit($0, in: .englishUS) } == [.promotionalText])
    }

    /// The release card took it back: the page follows without a request.
    @Test func aSubmissionTakenBackCanChangeAgain() async {
        let services = services(.waitingForReview)
        let versions = StoreVersionStore(queue: queue)
        let model = await makeModel(services, versions: versions)
        let requests = services.contentRequests.count
        versions.note(
            ReleaseVersion(id: "v2", versionString: "2.0", platform: "IOS", state: "DEVELOPER_REJECTED", timing: .manual), for: Fixtures.app.id
        )
        model.versionsDidChange()
        #expect(model.isVersionEditable)
        #expect(model.canEdit(.description, in: .englishUS))
        #expect(services.contentRequests.count == requests)
    }

    // MARK: - Languages

    /// Hebrew is only in the next version: people who use it see the
    /// English page, and the picker and tab stay where they are.
    @Test func aLanguageThatIsntLiveKeepsTheTab() async {
        let model = await makeModel(liveOnly)
        model.addLocale(.hebrew)
        #expect(model.tab == .next)
        #expect(model.editorLocale == .hebrew)
        model.edit(.name, in: .hebrew, to: "Lumen — יומן")

        model.tab = .live
        #expect(model.editorLocale == .hebrew)
        #expect(!model.isOnAppStore(.hebrew))
        #expect(model.languagePeopleSee(for: .hebrew) == .englishUS)
        #expect(model.languagePeopleSee(for: .german) == .german)
        #expect(!model.canEdit(.promotionalText, in: .hebrew))
        model.queueDidChange()
        #expect(model.tab == .live)
        #expect(model.editorLocale == .hebrew)
    }

    // MARK: - Two platforms

    @Test func eachPlatformHasItsOwnVersions() async {
        let mac = StorePageVersion(id: "m1", listingVersion: ListingVersion("3.0", state: .readyForDistribution), platform: "MAC_OS")
        var iOS = Fixtures.liveOnly
        iOS.versions.append(mac)
        var macContent = iOS
        macContent.version = mac
        macContent.ids.versionID = "m1"
        let model = await makeModel(FakeStorePageServices(contents: [iOS, macContent]))
        #expect(model.context?.platform == "IOS")
        model.startNextVersion()

        await model.selectPlatform("MAC_OS")
        #expect(model.context?.platform == "MAC_OS")
        #expect(model.context?.nextNumber == "3.1")
        #expect(model.context?.stage == .notStarted)
        #expect(model.tab == .live)
        model.startNextVersion()
        #expect(queue.drafts.map(\.platform) == ["IOS", "MAC_OS"])
    }
}
