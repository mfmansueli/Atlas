//
//  PromotedPurchasesModelTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The Promoted page's model: everything becomes a change in Review &
/// Push, every change can be undone.
@MainActor
@Suite("Promoted purchases page")
struct PromotedPurchasesModelTests {
    private typealias Data = PromotedTestData

    private let changes = ChangeQueue()
    private let studio = PromotedPictureStudio()
    private let support = PromotedAppSupportStore(defaults: nil)

    private func model(_ content: PromotedPurchasesContent) async -> PromotedPurchasesModel {
        let model = PromotedPurchasesModel(
            app: Data.app, services: FakePromotedServices(content), queue: changes, support: support, studio: studio,
            ledger: PromotedPictureLedger(defaults: nil), folder: Data.folder(), changeApp: ChangeAppStore()
        )
        model.products = { Data.products }
        await model.load()
        return model
    }

    @Test func promotingWaitsInReviewAndPush() async {
        let model = await model(Data.live([Data.lifetime]))
        var undo: (() -> Void)?
        model.showToast = { _, action in undo = action }
        model.promote(Data.annual, picture: Data.file())
        #expect(model.list.rows.map(\.owner) == [Data.lifetime, Data.annual], "It goes last")
        #expect(model.list.rows.last?.status == .notPushed(replacesPicture: false))
        #expect(!model.choices.contains { PromotedPurchaseOwner(product: $0) == Data.annual })
        undo?()
        #expect(changes.changes.isEmpty)
    }

    @Test func oneAppleHasntApprovedIsListedWithTheReason() async throws {
        let model = await model(PromotedPurchasesContent())
        let waiting = try #require(model.choices.first { !$0.canBePromoted })
        #expect(model.choiceDetail(waiting) == "Apple hasn’t approved it yet")
    }

    @Test func movingAndUndoingTheOrder() async {
        let model = await model(Data.live([Data.annual, Data.lifetime, Data.monthly]))
        #expect(!model.canMove(Data.annual, by: -1))
        model.move(Data.monthly, by: -1)
        #expect(model.list.rows.map(\.owner) == [Data.annual, Data.monthly, Data.lifetime])
        #expect(changes.changes.count == 1)
        model.move(Data.monthly, to: Data.annual)
        #expect(model.list.rows.map(\.owner) == [Data.monthly, Data.annual, Data.lifetime])
        #expect(changes.changes.count == 1, "One change lists the whole order")
        model.undoOrder()
        #expect(changes.changes.isEmpty)
        model.move(Data.lifetime, by: 1)
        model.move(Data.lifetime, by: -1)
        #expect(changes.changes.isEmpty, "Moved back, there's nothing to push")
    }

    @Test func stoppingTakesTheNewPictureBack() async {
        let model = await model(Data.live([Data.annual, Data.lifetime]))
        model.setPicture(Data.file(), for: Data.annual)
        #expect(model.list.rows.first?.status == .notPushed(replacesPicture: true))
        model.stop(Data.annual)
        #expect(changes.changes.compactMap(PromotedPurchaseChangeBuilder.kind) == [.stop])
        #expect(model.list.rows.first { $0.owner == Data.annual }?.isLeaving == true)
        model.keepPromoting(Data.annual)
        #expect(changes.changes.isEmpty)
    }

    @Test func stoppingOneThatWasOnlyAddedTakesItBack() async {
        let model = await model(Data.live([Data.lifetime]))
        model.promote(Data.annual, picture: Data.file())
        model.stop(Data.annual)
        #expect(changes.changes.isEmpty)
        #expect(model.list.rows.map(\.owner) == [Data.lifetime])
    }

    @Test func twentyIsTheMost() async {
        let owners = (1...PromotedPurchase.limit).map { PromotedPurchaseOwner(kind: .inAppPurchase, id: "\($0)") }
        let model = await model(Data.live(owners))
        #expect(model.state.isFull)
        #expect(model.list.subtitle == PromotedPurchaseList.fullText)
        let proposal = PromotedPurchaseChangeBuilder.proposed(
            PromotedPurchaseChangeBuilder.add(Data.purchase(Data.annual), picture: Data.file(), appID: Data.app.id, source: .assistant(client: "Claude Code")),
            why: "Why.", layers: nil
        )
        model.queue.put(proposal)
        #expect(model.acceptProblem(proposal) == PromotedPurchaseList.fullText)
        model.accept(proposal)
        #expect(model.suggestions.count == 1, "It still waits")
    }

    @Test func aProposalIsAcceptedOrDismissed() async throws {
        let model = await model(Data.live([Data.lifetime]))
        model.queue.put(PromotedPurchaseChangeBuilder.proposed(
            PromotedPurchaseChangeBuilder.add(Data.purchase(Data.annual), picture: Data.file(), appID: Data.app.id, source: .assistant(client: "Claude Code")),
            why: "7 of 10 pick it.", layers: nil
        ))
        #expect(model.list.rows.count == 1, "A suggestion isn't in the list")
        let proposal = try #require(model.suggestions.first)
        var undo: (() -> Void)?
        model.showToast = { _, action in undo = action }
        model.dismiss(proposal)
        #expect(model.suggestions.isEmpty)
        undo?()
        #expect(model.suggestions.map(\.id) == [proposal.id])
        model.accept(proposal)
        #expect(model.suggestions.isEmpty)
        #expect(model.list.rows.map(\.owner) == [Data.lifetime, Data.annual])
        #expect(changes.changes.first?.isBlocked == false)
    }

    @Test func aFailedFirstReadSaysWhy() async {
        let services = FakePromotedServices()
        services.answer = .failure(.invalidResponse)
        let model = PromotedPurchasesModel(
            app: Data.app, services: services, queue: changes, support: support,
            studio: studio, ledger: PromotedPictureLedger(defaults: nil), folder: Data.folder(), changeApp: ChangeAppStore()
        )
        await model.load()
        guard case .failed = model.reading else {
            Issue.record("It should say it failed")
            return
        }
    }

    /// Added with the picture App Store Connect has: the row shows it, and
    /// its texts.
    @Test func anAddedOneShowsAppStoreConnectsPicture() async {
        changes.upsert(PromotedPurchaseChangeBuilder.add(Data.purchase(Data.annual), picture: nil, appID: Data.app.id))
        let texts = ["en-US": PurchaseVersion.Text(name: "Lumen Plus Annual", detail: "Everything, for a year")]
        let services = FakePromotedServices(otherVersions: [Data.annual.key: [Data.version(1, "APPROVED", picture: "a", texts: texts)]])
        let model = PromotedPurchasesModel(
            app: Data.app, services: services, queue: changes, support: support, studio: studio, ledger: PromotedPictureLedger(defaults: nil),
            folder: Data.folder(), changeApp: ChangeAppStore()
        )
        model.products = { Data.products }
        await model.load()
        #expect(model.list.rows.first?.picture != .missing)
        #expect(model.list.rows.first?.line.hasPrefix("Everything, for a year") == true)
    }

    // MARK: - The app's code

    @Test func theProjectAnswersBeforeThePersonIsAsked() async {
        support.note(PromotedAppSupport.Scan(evidence: nil, readAt: .now), for: Data.app.id, liveVersion: "1.4")
        let model = await model(Data.live([Data.annual]))
        model.liveVersion = { "1.4" }
        #expect(model.supportState == .missing)
        #expect(model.list.rows.first?.status == .waitingForApp(pictureIsReady: false))
        model.scanProject = {
            PromotedAppSupport.Scan(evidence: .init(what: "PurchaseIntent", file: "App/Store.swift", line: 3), readAt: .now)
        }
        await model.lookAtProject()
        #expect(model.supportState == .waitingForBuild)
        model.answer(.canFinish)
        #expect(model.supportState == .supported)
        #expect(model.list.rows.first?.status == .onAppStore)
    }

    // MARK: - Make the Picture…

    @Test func anAskMakesAPlaceForThePictures() async {
        let model = await model(PromotedPurchasesContent())
        var asked: WorkspaceAutopilotAsk?
        model.startAsk = { ask, _ in
            asked = ask
            return .sent
        }
        model.makePicture(for: Data.annual)
        #expect(asked?.purpose == .promotedPicture(productID: "lumen.annual"))
        #expect(studio.runs(for: Data.app.id).map(\.step) == [.making])
        #expect(changes.changes.isEmpty)
        model.forgetPictures(of: Data.annual)
        #expect(studio.runs.isEmpty)
    }

    @Test func aBusyAssistantLeavesNothingWaiting() async {
        let model = await model(PromotedPurchasesContent())
        model.startAsk = { _, _ in .busy }
        model.makePicture(for: Data.annual)
        #expect(studio.runs.isEmpty)
        #expect(model.makeNotice != nil)
        model.startAsk = { _, didNotStart in
            didNotStart()
            return .sent
        }
        model.makePicture(for: Data.annual)
        #expect(studio.runs.isEmpty, "No folder was chosen")
    }

    @Test func thePickedPictureClosesTheRun() async {
        let model = await model(PromotedPurchasesContent())
        model.startAsk = { _, _ in .copied }
        model.makePicture(for: Data.annual)
        #expect(model.makeNotice != nil)
        let key = PromotedPictureRun.Key(appID: Data.app.id, owner: Data.annual)
        studio.add(PromotedPictureProposal(file: Data.file(), idea: "A moon", arrivedAt: .now), to: key)
        model.promote(Data.annual, picture: Data.file())
        #expect(studio.runs.isEmpty)
        #expect(model.queue.waiting.pictures[Data.annual]?.checksum == Data.file().checksum)
    }

    @Test func aPictureAnotherPurchaseHasIsRefused() async {
        let model = await model(PromotedPurchasesContent())
        model.promote(Data.annual, picture: Data.file())
        #expect(model.conflict(of: Data.file(), for: Data.lifetime)?.contains("Lumen Plus Annual") == true)
        #expect(model.conflict(of: Data.file(), for: Data.annual) == nil)
        #expect(model.conflict(of: Data.file("other.png"), for: Data.lifetime) == nil)
    }
}
