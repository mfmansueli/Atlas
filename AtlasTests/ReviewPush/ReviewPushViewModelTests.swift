//
//  ReviewPushViewModelTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

@MainActor
@Suite("ReviewPushViewModel")
struct ReviewPushViewModelTests {
    private let queue = ChangeQueue()

    private func makeViewModel(selectedAppID: StoreApp.ID? = "lumen", confirmation: PushConfirmation = .overFifty) -> ReviewPushViewModel {
        let push = PushController(queue: queue, history: PushHistory(), transport: FakePushTransport())
        return ReviewPushViewModel(
            queue: queue,
            push: push,
            selectedAppID: selectedAppID,
            appName: { $0 == "lumen" ? "Lumen Journal" : "Habitat" },
            pushConfirmation: confirmation
        )
    }

    private func fill() {
        queue.upsert(contentsOf: [
            PushFixtures.price("BRA"),
            PushFixtures.price("MEX"),
            PushFixtures.listing("Subtitle", source: .machineTranslation),
            PushFixtures.listing("Keywords", source: .assistant(client: "Claude Code")),
            PushFixtures.listing("Name", app: "habitat"),
        ])
    }

    @Test func opensOnTheSelectedAppWhenItHasChanges() {
        fill()
        let vm = makeViewModel()
        #expect(vm.scope == .thisApp)
        #expect(vm.thisAppCount == 4)
        #expect(vm.allAppsCount == 5)
        #expect(makeViewModel(selectedAppID: "quiet").scope == .allApps)
    }

    @Test func groupsByAppThenHeading() {
        fill()
        let vm = makeViewModel()
        vm.scope = .allApps
        #expect(vm.appGroups.map(\.appName) == ["Lumen Journal", "Habitat"])
        #expect(vm.appGroups[0].groups.map(\.title) == ["Subscription Pricing · Annual", "Store Page · version 1.4"])
        #expect(vm.appGroups[0].groups[0].changes.count == 2)
        #expect(vm.appGroups[0].groups[0].groupID == "annual")
    }

    @Test func sourceFilterCountsEachSourceInScope() {
        fill()
        let vm = makeViewModel()
        #expect(vm.sourceOptions.map(\.title) == ["All", "You", "Machine translation", "Claude Code"])
        #expect(vm.sourceOptions.map(\.count) == [4, 2, 1, 1])
        vm.sourceFilter = .machineTranslation
        #expect(vm.visibleChanges.map(\.id) == ["listing.de.Subtitle"])
        #expect(vm.assistantsInScope.isEmpty)
        vm.sourceFilter = nil
        #expect(vm.assistantsInScope == ["Claude Code"])
    }

    @Test func theScopeSwitchAndSourceFilterShowOnlyWithAChoice() {
        queue.upsert(contentsOf: [PushFixtures.price("BRA"), PushFixtures.price("MEX")])
        let vm = makeViewModel()
        #expect(!vm.showsScopeSwitch)
        #expect(!vm.showsSourceFilter)

        queue.upsert(PushFixtures.listing("Name", app: "habitat"))
        queue.upsert(PushFixtures.listing("Subtitle", source: .machineTranslation))
        #expect(vm.showsScopeSwitch)
        #expect(vm.showsSourceFilter)
    }

    @Test func aPickedSourceKeepsTheFilterShowing() {
        queue.upsert(PushFixtures.listing("Keywords", source: .assistant(client: "Claude Code")))
        let vm = makeViewModel()
        #expect(!vm.showsSourceFilter)
        vm.sourceFilter = .assistant("Claude Code")
        #expect(vm.showsSourceFilter)
    }

    @Test func blockedChangesNeedAttentionAndArentPushable() {
        fill()
        var blocked = PushFixtures.price("ARG")
        blocked.remoteConflict = RemoteConflict(remoteRawValue: "1", remoteDisplayValue: "$1")
        queue.upsert(blocked)
        let vm = makeViewModel()
        #expect(vm.attentionCount == 1)
        #expect(vm.subtitle == "5 changes · 1 needs attention")
        #expect(vm.pushableChanges.count == 4)
        #expect(!vm.pushableChanges.contains { $0.id == blocked.id })
    }

    @Test func selectionPushesOnlyCheckedChanges() async {
        fill()
        let vm = makeViewModel()
        vm.toggle("price.annual.BRA")
        #expect(vm.selectedPushableChanges.map(\.id) == ["price.annual.BRA"])
        #expect(vm.estimate.requestCount == 1)
        vm.startPush(vm.selectedPushableChanges)
        await vm.push.waitUntilFinished()
        #expect(queue.change(id: "price.annual.BRA") == nil)
        #expect(vm.selection.isEmpty)
        #expect(queue.totalCount == 4)
    }

    @Test func discardAllRemovesOnlyWhatShows() {
        fill()
        let vm = makeViewModel()
        vm.sourceFilter = .you
        vm.discardVisible()
        #expect(queue.changes.map(\.id) == ["listing.de.Subtitle", "listing.de.Keywords", "listing.de.Name"])
    }

    @Test func rejectingAnAssistantDropsItsProposalsAndResetsTheFilter() {
        fill()
        let vm = makeViewModel()
        vm.sourceFilter = .assistant("Claude Code")
        vm.rejectAll(fromAssistant: "Claude Code")
        #expect(vm.sourceFilter == nil)
        #expect(!queue.changes.contains { $0.source.isAssistant })
    }

    @Test func largePushesAndPriceIncreasesAskFirst() {
        let vm = makeViewModel()
        let small = [PushFixtures.price("BRA", delta: -5)]
        #expect(vm.confirmationMessage(for: small) == nil)
        let increase = [PushFixtures.price("BRA", delta: 12)]
        #expect(vm.confirmationMessage(for: increase)?.contains("1 prices go up") == true)
        let many = (0..<51).map { PushFixtures.price("T\($0)", delta: -5) }
        #expect(vm.confirmationMessage(for: many)?.contains("51 changes") == true)
        #expect(makeViewModel(confirmation: .never).confirmationMessage(for: many) == nil)
    }

    /// A cut of 30% or more lowers what everyone pays: it asks like an
    /// increase, saying what, who, when and how to undo it (risk level 3).
    @Test func largePriceCutsAskFirstToo() throws {
        let vm = makeViewModel()
        #expect(vm.confirmationMessage(for: [PushFixtures.price("BRA", delta: -29)]) == nil)
        let one = try #require(vm.confirmationMessage(for: [PushFixtures.price("BRA", delta: -30)]))
        #expect(one.hasPrefix("1 price drops by 30% or more."))
        #expect(one.contains("Restore Previous Values"))
        let two = try #require(vm.confirmationMessage(for: [PushFixtures.price("BRA"), PushFixtures.price("ARG", delta: -55)]))
        #expect(two.hasPrefix("2 prices drop by 30% or more."))
        // Offers live in Pricing too, but set no price.
        var offer = PushFixtures.price("BRA", delta: -50)
        offer.id = "introOffer.lumen.annual"
        #expect(vm.confirmationMessage(for: [offer]) == nil)
    }

    // MARK: - After a version's texts went

    @Test func aVersionsTextsSayWhenTheyGoLiveAndOfferSubmit() async {
        queue.upsert(Self.versionText("whatsNew"))
        let vm = makeViewModel()
        let version = ReviewPushVersion(appID: "lumen", versionID: "v14", versionString: "1.4", canSubmit: true)
        vm.editableVersion = { version }
        #expect(vm.pushedVersion == nil, "Nothing pushed yet")
        vm.startPush(queue.changes)
        await vm.push.waitUntilFinished()
        #expect(vm.versionDoneNote == "Goes live after 1.4’s review.")
        #expect(vm.offersSubmit)
        vm.editableVersion = { ReviewPushVersion(appID: "lumen", versionID: "v14", versionString: "1.4", canSubmit: false) }
        #expect(!vm.offersSubmit, "No build ready to go with it")
    }

    /// Promotional Text written for the version comes out with it; the App
    /// Store version's has that version's ID.
    @Test func otherVersionsTextsDontWaitForItsReview() {
        let version = ReviewPushVersion(appID: "lumen", versionID: "v14", versionString: "1.4", canSubmit: true)
        #expect(version.holds(Self.versionText("description")))
        #expect(version.holds(Self.versionText("promotionalText")))
        #expect(!version.holds(Self.versionText("promotionalText", versionID: "v13")))
        #expect(!version.holds(Self.versionText("whatsNew", versionID: "v15")))
        #expect(!version.holds(PushFixtures.listing("Subtitle")))
    }

    private static func versionText(_ field: String, versionID: String = "v14") -> PendingChange {
        var change = PushFixtures.listing(field)
        change.id = "storePage.lumen.version.\(versionID).de-DE.\(field)"
        return change
    }
}
