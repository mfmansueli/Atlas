//
//  ScreenshotsWatchSizeViewModelTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// The Apple Watch size on the Screenshots page: the sheet, the New size
/// note with Keep the Old Size, and the kept screenshots while they wait to
/// go back.
@MainActor
@Suite("Screenshots page · Apple Watch size")
struct ScreenshotsWatchSizeViewModelTests {
    private typealias Fixtures = WatchSizeLanguagesFixtures
    private typealias Push = ScreenshotPushTestFixtures

    private func model(
        _ document: ScreenshotsDocument, live: LiveScreenshots, state: ScreenshotPushState? = nil
    ) async throws -> (model: ScreenshotsViewModel, services: FakeScreenshotsServices, push: FakeScreenshotPushServices) {
        let services = FakeScreenshotsServices(document: document, live: live)
        let push = FakeScreenshotPushServices(context: Push.context())
        for image in Fixtures.backup().images {
            try push.backupStore.keep(Data("kept".utf8), as: image, appID: Push.app.id, date: Fixtures.pushDate)
        }
        if let state { try push.stateStore.save(state, appID: Push.app.id) }
        let model = ScreenshotsViewModel(
            app: Push.app, services: FakePushingScreenshotsServices(base: services, push: push), context: Push.context()
        )
        await model.load()
        model.renderQueue.cancel()
        model.displayType = .watch
        return (model, services, push)
    }

    @Test func theSheetSaysHowManyANewSizeNeeds() async throws {
        let (model, _, _) = try await model(Fixtures.changed(in: []), live: Fixtures.oldLive)
        #expect(model.watchSizes.count == 6)
        #expect(model.watchSizeInUse == Fixtures.oldSize)
        #expect(model.opensSizeSheet(.watch))
        #expect(!model.opensSizeSheet(.iPhone))
        #expect(model.watchSizeNeed.title == "6 new screenshots to add")
        #expect(model.watchSizeNeed.detail == "2 in each of your 3 languages. The ones you have now stay on the App Store until you push.")
        #expect(model.watchSizeChange == nil)

        model.importWatchCaptures(at: Fixtures.newSize)
        #expect(model.watchSizeToImport == Fixtures.newSize)
        #expect(model.handSheet == .importFolder)
    }

    @Test func aNewSizeIsSaidOnThePage() async throws {
        let (model, _, _) = try await model(Fixtures.changed(), live: Fixtures.oldLive)
        let change = try #require(model.watchSizeChange)
        #expect(change.title == "New size: 422 × 514 px")
        #expect(change.detail == "When you push, the old set at 396 × 484 px comes off the App Store page.")
        #expect(change.languagesLeft.isEmpty)
    }

    /// The note says the old set comes off: the page doesn't list it too.
    @Test func thePageListsOnlyTheNewSize() async throws {
        let (model, _, _) = try await model(Fixtures.changed(), live: Fixtures.oldLive)
        for code in Fixtures.locales {
            let items = model.handPageItems(locale: code, displayType: .watch)
            #expect(items.map(\.isDeleted) == [false, false], "\(code)")
            #expect(items.compactMap { model.handPixelSize(of: $0.cell) } == [Fixtures.newSize, Fixtures.newSize], "\(code)")
        }
        let notPushed = model.stripLanguages.filter { Fixtures.locales.contains($0.locale.code) }.map(\.notPushed)
        #expect(notPushed == [2, 2, 2])
        #expect(model.hasHandChangesWaiting)
    }

    @Test func nothingByHandWaitsInASetAsItIs() async throws {
        let (model, _, _) = try await model(Fixtures.changed(in: []), live: Fixtures.oldLive)
        #expect(!model.hasHandChangesWaiting)
    }

    @Test func aLanguageStillAtTheOldSizeIsNamed() async throws {
        let (model, _, _) = try await model(Fixtures.changed(in: ["en-US", "de-DE"]), live: Fixtures.oldLive)
        let change = try #require(model.watchSizeChange)
        #expect(change.detail.hasSuffix("Japanese still needs the new size."))
    }

    @Test func keepTheOldSizeTakesTheNewOnesBack() async throws {
        let (model, services, _) = try await model(Fixtures.changed(), live: Fixtures.oldLive)
        await model.keepOldWatchSize()
        #expect(services.storedDocument?.handSets == nil)
        #expect(model.watchSizeChange == nil)
        #expect(model.watchSizeInUse == Fixtures.oldSize)
        #expect(model.captionToast?.text == "Kept 396 × 484 px. The new screenshots won’t be pushed.")

        await model.undoCaptionToast()
        #expect(model.watchSizeChange?.newSize == Fixtures.newSize)
    }

    /// Until the push the page shows what goes back, as not pushed, and the
    /// document keeps what it has.
    @Test func whatGoesBackIsOnThePage() async throws {
        let state = ScreenshotPushState(restores: Fixtures.draft().requests)
        let document = Fixtures.pushed
        let (model, services, _) = try await model(document, live: Fixtures.newLive, state: state)
        for code in Fixtures.locales {
            let items = model.handPageItems(locale: code, displayType: .watch).filter { !$0.isDeleted }
            #expect(items.count == 2, "\(code)")
            let waiting = items.filter(\.cell.state.isPending)
            #expect(waiting.count == 2, "\(code)")
            #expect(items.compactMap(\.cell.image.handFile).map(\.pixelSize) == [Fixtures.oldSize, Fixtures.oldSize], "\(code)")
        }
        #expect(model.watchSizeInUse == Fixtures.oldSize)
        #expect(model.watchSizeChange == nil, "No New size note: it's the old one coming back")
        #expect(services.storedDocument == document)
    }

    @Test func aSetThatWaitsToGoBackDoesntChange() async throws {
        let state = ScreenshotPushState(restores: Fixtures.draft().requests)
        let document = Fixtures.pushed
        let (model, services, _) = try await model(document, live: Fixtures.newLive, state: state)
        model.pageLocale = .german
        await model.addHand([ScreenshotHandTestFiles.chosen("more.png", size: Fixtures.oldSize)], scope: .one)
        #expect(services.storedDocument == document)
        #expect(model.notice == "The previous screenshots are in Review & Push. Push or discard them first.")
    }

    @Test func discardingTheRestoreShowsWhatsLiveAgain() async throws {
        let state = ScreenshotPushState(restores: Fixtures.draft().requests)
        let (model, _, push) = try await model(Fixtures.pushed, live: Fixtures.newLive, state: state)
        #expect(!model.restoredShots.isOutOfDate)
        var discarded = state
        discarded.keptRestores = Set(state.restores.flatMap(\.images).map(\.id))
        try push.stateStore.save(discarded, appID: Push.app.id)
        #expect(model.restoredShots.isOutOfDate)
        await model.load()
        #expect(model.watchSizeInUse == Fixtures.newSize)
        #expect(!model.restoredShots.isRestoring(on: .watch))
    }
}
#endif
