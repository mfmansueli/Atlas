//
//  FreeAppChoiceTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Board 102: “Which app is yours to manage on Free?” instead of Free
/// silently keeping the first app; the most active app picked first; the
/// once-a-month switch; Pro never asked.
@MainActor
@Suite("Free app choice")
struct FreeAppChoiceTests {
    private let alba = StoreApp(id: "1", name: "Alba", bundleID: "com.lima.alba")
    private let bruma = StoreApp(id: "2", name: "Bruma", bundleID: "com.lima.bruma")
    private let cue = StoreApp(id: "3", name: "Cue", bundleID: "com.lima.cue")

    private func choice(_ counts: [Int?], currentID: StoreApp.ID? = nil) -> FreeAppChoice {
        FreeAppChoice(
            options: zip([alba, bruma, cue], counts).map { FreeAppOption(app: $0, waitingCount: $1) },
            currentID: currentID
        )
    }

    private func gate(isPro: Bool = false) throws -> ProGate {
        let defaults = try #require(UserDefaults(suiteName: "FreeAppChoiceTests.\(UUID().uuidString)"))
        return ProGate(entitlements: Entitlements(store: FakeProStore(), override: isPro ? true : nil), defaults: defaults)
    }

    // MARK: - The list

    @Test func theMostActiveAppIsMarkedAndPicked() {
        let choice = choice([2, 8, 0])
        #expect(choice.mostActiveID == bruma.id)
        #expect(choice.preselectedID == bruma.id)
    }

    @Test func whenNothingWaitsNoAppIsMostActive() {
        let choice = choice([0, nil, 0])
        #expect(choice.mostActiveID == nil)
        #expect(choice.preselectedID == alba.id, "The first app is picked")
    }

    @Test func aTieGoesToTheFirstListed() {
        #expect(choice([5, 5, 1]).mostActiveID == alba.id)
    }

    @Test func switchingStartsOnTheCurrentApp() {
        #expect(choice([2, 8, 0], currentID: cue.id).preselectedID == cue.id)
    }

    @Test func eachRowSaysWhatWaits() {
        #expect(FreeAppChoice.line(for: FreeAppOption(app: alba, waitingCount: 8)) == "8 things need you")
        #expect(FreeAppChoice.line(for: FreeAppOption(app: alba, waitingCount: 1)) == "1 thing needs you")
        #expect(FreeAppChoice.line(for: FreeAppOption(app: alba, waitingCount: 0)) == "Nothing needs you")
        #expect(FreeAppChoice.line(for: FreeAppOption(app: alba, waitingCount: nil)) == nil)
    }

    @Test func voiceOverReadsTheNameThenWhatWaits() {
        #expect(FreeAppChoice.accessibilityText(for: FreeAppOption(app: alba, waitingCount: 8)) == "Alba. 8 things need you")
        #expect(FreeAppChoice.accessibilityText(for: FreeAppOption(app: alba, waitingCount: nil)) == "Alba")
    }

    @Test func theWordsAreTheBoards() {
        #expect(FreeAppChoice.manageTitle("Alba") == "Manage Alba")
        let four = FreeAppChoice(options: [alba, bruma, cue, alba].map { FreeAppOption(app: $0, waitingCount: 0) })
        #expect(four.footer == "Atlas reads all 4 apps; Free changes only the one you pick.")
    }

    // MARK: - Which app the library opens on

    @Test func proOpensTheFirstApp() {
        #expect(FreeAppChoice.initialSelection(apps: ["1", "2"], isFree: false, freeAppID: nil, needsChoice: false) == "1")
    }

    @Test func freeWithTheChoiceToMakeOpensNone() {
        #expect(FreeAppChoice.initialSelection(apps: ["1", "2"], isFree: true, freeAppID: nil, needsChoice: true) == nil)
    }

    @Test func freeOpensItsApp() {
        #expect(FreeAppChoice.initialSelection(apps: ["1", "2"], isFree: true, freeAppID: "2", needsChoice: false) == "2")
        #expect(FreeAppChoice.initialSelection(apps: ["1"], isFree: true, freeAppID: "9", needsChoice: false) == "1")
    }

    @Test func theLibraryAsksItsInitialSelection() async {
        let vm = AppListViewModel(services: FakeAppListServices(apps: [alba, bruma]))
        vm.initialSelection = { _ in nil }
        await vm.load()
        #expect(vm.selectedAppID == nil)
        vm.initialSelection = { $0.last?.id }
        await vm.load()
        #expect(vm.selectedAppID == bruma.id)
    }

    // MARK: - The gate

    @Test func freeAsksOnlyWithMoreThanOneApp() throws {
        let gate = try gate()
        #expect(gate.needsFreeAppChoice(appCount: 3))
        #expect(!gate.needsFreeAppChoice(appCount: 1), "One app is Free's without asking")
        #expect(!gate.needsFreeAppChoice(appCount: 0))
    }

    @Test func proIsNeverAsked() throws {
        #expect(try !gate(isPro: true).needsFreeAppChoice(appCount: 3))
    }

    @Test func manageMakesItFreesAppForGood() throws {
        let defaults = try #require(UserDefaults(suiteName: "FreeAppChoiceTests.\(UUID().uuidString)"))
        let gate = ProGate(entitlements: Entitlements(store: FakeProStore()), defaults: defaults)
        gate.chooseFreeApp("2", name: "Bruma")
        #expect(gate.freeAppID == "2")
        #expect(!gate.needsFreeAppChoice(appCount: 3))
        #expect(gate.mayOpen(appID: "2"))
        #expect(!gate.mayOpen(appID: "1"))
        let later = ProGate(entitlements: Entitlements(store: FakeProStore()), defaults: defaults)
        #expect(later.freeAppID == "2")
        #expect(later.freeAppName == "Bruma")
        #expect(later.freeAppChosenAt != nil)
    }

    @Test func switchingWaitsAMonth() throws {
        let gate = try gate()
        let chosen = Date(timeIntervalSince1970: 1_800_000_000)
        gate.chooseFreeApp("2", name: "Bruma", now: chosen)
        let week = chosen.addingTimeInterval(7 * 86400)
        #expect(gate.nextFreeAppSwitch(now: week) != nil)
        gate.requestFreeAppSwitch(now: week)
        #expect(!gate.isChoosingFreeApp, "Not before a month")
        let later = chosen.addingTimeInterval(40 * 86400)
        #expect(gate.nextFreeAppSwitch(now: later) == nil)
        gate.requestFreeAppSwitch(now: later)
        #expect(gate.isChoosingFreeApp)
        #expect(gate.needsFreeAppChoice(appCount: 3))
        gate.chooseFreeApp("3", name: "Cue", now: later)
        #expect(!gate.isChoosingFreeApp)
        #expect(gate.freeAppID == "3")
    }
}
