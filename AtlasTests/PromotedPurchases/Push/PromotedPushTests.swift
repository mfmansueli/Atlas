//
//  PromotedPushTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// A push of promoted purchases against an App Store Connect that
/// remembers: the order goes last with the IDs the push made, and trying
/// again never makes something twice.
@MainActor
@Suite("Promoted purchases · push")
struct PromotedPushTests {
    private typealias Data = PromotedTestData
    private typealias Builder = PromotedPurchaseChangeBuilder

    private let folder = PromotedTestData.folder()

    private func file(_ name: String) throws -> PromotedPictureFile {
        try folder.save(Data.png(), fileName: name, appID: "app1")
    }

    private func add(_ owner: PromotedPurchaseOwner) throws -> PendingChange {
        try Builder.add(Data.purchase(owner), picture: file("\(owner.id).png"), appID: "app1", folder: folder)
    }

    private func push(_ changes: [PendingChange], to store: FakePromotedStore) async -> PushController {
        let queue = ChangeQueue(changes: changes)
        let controller = PushController(queue: queue, history: PushHistory(), transport: store)
        controller.push(changes)
        await controller.waitUntilFinished()
        return controller
    }

    private func approved(_ owners: [PromotedPurchaseOwner]) -> FakePromotedStore.State {
        var state = FakePromotedStore.State()
        state.promotions = owners.map { .init(id: "p-\($0.id)", owner: $0) }
        for owner in owners {
            state.versions[owner.key] = [.init(id: "v-\(owner.id)", number: 1, state: "APPROVED", pictures: [
                .init(id: "old-\(owner.id)", fileName: "old.png", delivery: "COMPLETE"),
            ])]
        }
        return state
    }

    @Test func aNewPurchaseGetsItsPictureThenItsPromotion() async throws {
        let store = FakePromotedStore()
        _ = try await push([add(Data.annual)], to: store)
        #expect(store.order == [Data.annual])
        let version = try #require(store.now.versions[Data.annual.key]?.first)
        #expect(version.pictures.map(\.fileName) == ["s-annual.png"])
        #expect(version.pictures.first?.delivery == "COMPLETE")
        #expect(store.now.uploads == 1)
        #expect(!store.sent.contains { $0.contains("reviewSubmission") }, "A push only uploads")
    }

    @Test func theOrderGoesLastWithTheNewIDs() async throws {
        let store = FakePromotedStore(approved([Data.lifetime]))
        let order = Builder.order([Data.annual, Data.lifetime].map(Data.purchase), before: [Data.lifetime, Data.annual].map(Data.purchase), appID: "app1")
        _ = try await push([order, add(Data.annual)], to: store)
        #expect(store.order == [Data.annual, Data.lifetime])
        #expect(store.sent.last == "PATCH /v1/apps/app1/relationships/promotedPurchases")
    }

    @Test func stopsGoFirst() throws {
        let stop = Builder.stop(Data.purchase(Data.lifetime), promotionID: "p", appName: "Lumen", appID: "app1")
        let order = Builder.order([Data.purchase(Data.annual)], before: [], appID: "app1")
        let add = try add(Data.annual)
        let other = PendingChange(
            id: "price.1", appID: "app1", section: .subscriptionPricing, group: "", title: "", oldValue: "", newValue: "", source: .you, requests: []
        )
        #expect(PromotedPurchasePushOrder.sorted([order, other, add, stop]).map(\.id) == [stop.id, other.id, add.id, order.id])
    }

    @Test(arguments: ["POST /v1/promotedPurchases", "PATCH /v2/subscriptionImages", "POST /v2/subscriptionImages", "POST /v1/subscriptionVersions"])
    func tryingAgainNeverMakesItTwice(failing: String) async throws {
        let store = FakePromotedStore()
        store.change { $0.failsOnce = failing }
        let controller = try await push([add(Data.annual)], to: store)
        #expect(store.order.isEmpty || failing.contains("promotedPurchases"))
        controller.retryFailed()
        await controller.waitUntilFinished()
        #expect(store.order == [Data.annual])
        #expect(store.now.versions[Data.annual.key]?.count == 1)
        #expect(store.now.versions[Data.annual.key]?.first?.pictures.count == 1)
        #expect(store.now.versions[Data.annual.key]?.first?.pictures.first?.delivery == "COMPLETE")
    }

    /// The promotion was made and the answer got lost: the next push finds
    /// it, by itself.
    @Test func aPromotionThatExistsIsKept() async throws {
        var state = approved([Data.annual])
        state.promotions[0].isEnabled = false
        let store = FakePromotedStore(state)
        let id = try await PromotedPurchaseCreate(appID: "app1", owner: Data.annual).send(via: store)
        #expect(id == "p-s-annual")
        #expect(store.sent == ["PATCH /v1/promotedPurchases/p-s-annual"], "Turned back on, not made again")
        #expect(store.now.promotions.first?.isEnabled == true)
    }

    /// The version people see can't change: its picture stays, and the new
    /// one goes into the next version, alone.
    @Test func aNewPictureLeavesTheAppStoresAlone() async throws {
        let store = FakePromotedStore(approved([Data.annual]))
        let change = try Builder.picture(file("new.png"), for: Data.purchase(Data.annual), replacesLive: true, appID: "app1", folder: folder)
        _ = await push([change], to: store)
        let versions = try #require(store.now.versions[Data.annual.key])
        #expect(versions.count == 2)
        #expect(versions[0].pictures.map(\.id) == ["old-s-annual"])
        #expect(versions[1].pictures.map(\.fileName) == ["new.png"])
    }

    @Test func whenAppleTakesOnePictureTheOldOneGoesFirst() async throws {
        var state = FakePromotedStore.State()
        state.takesOnePicture = true
        state.versions[Data.annual.key] = [.init(id: "v1", number: 1, state: "PREPARE_FOR_SUBMISSION", pictures: [
            .init(id: "old", fileName: "old.png", delivery: "COMPLETE"),
        ])]
        let store = FakePromotedStore(state)
        let picture = try file("new.png")
        let push = PromotedPicturePush(
            owner: Data.annual, fileName: picture.fileName, fileSize: picture.byteCount,
            path: folder.url(for: picture, appID: "app1").path(percentEncoded: false), checksum: picture.checksum
        )
        let sent = try await PromotedPictureUpload(push: push, transport: store).send(versionID: "v1")
        #expect(!sent.wasRejected)
        #expect(store.now.versions[Data.annual.key]?.first?.pictures.map(\.fileName) == ["new.png"])
    }

    @Test func aPictureForARejectedVersionIsNoted() async throws {
        var state = approved([Data.annual])
        state.versions[Data.annual.key]?[0].state = "REJECTED"
        let store = FakePromotedStore(state)
        let picture = try file("new.png")
        let push = PromotedPicturePush(
            owner: Data.annual, fileName: picture.fileName, fileSize: picture.byteCount,
            path: folder.url(for: picture, appID: "app1").path(percentEncoded: false), checksum: picture.checksum
        )
        let sent = try await PromotedPictureUpload(push: push, transport: store).send(versionID: "v-s-annual")
        #expect(sent.wasRejected)
        let ledger = PromotedPictureLedger(defaults: nil)
        ledger.note(uploaded: sent.pictureID)
        #expect(ledger.pictureIDs == [sent.pictureID])
        ledger.settle([PurchaseVersion(id: "v", number: 1, state: "IN_REVIEW", pictures: [Data.picture(sent.pictureID)])])
        #expect(ledger.pictureIDs.isEmpty)
    }

    @Test func aMissingFileSaysSo() async {
        let push = PromotedPicturePush(owner: Data.annual, fileName: "gone.png", fileSize: 1, path: "/nowhere/gone.png", checksum: "")
        await #expect(throws: PromotedPushError.fileMissing(fileName: "gone.png")) {
            _ = try await PromotedPictureUpload(push: push, transport: FakePromotedStore()).send(versionID: "v1")
        }
    }

    @Test func anOrderWaitsForAPurchaseStillInTheQueue() async {
        let store = FakePromotedStore(approved([Data.lifetime]))
        let order = PromotedOrderWrite(appID: "app1", owners: [Data.annual, Data.lifetime])
        await #expect(throws: PromotedPushError.orderNeedsAdditions) {
            try await order.send(via: store, isWaiting: { $0 == Data.annual })
        }
        #expect(store.sent.isEmpty)
    }

    @Test func theSameOrderSendsNothing() async throws {
        let store = FakePromotedStore(approved([Data.lifetime, Data.annual]))
        try await PromotedOrderWrite(appID: "app1", owners: [Data.lifetime, Data.annual]).send(via: store, isWaiting: { _ in false })
        #expect(store.sent.isEmpty)
    }

    /// Someone promoted another in App Store Connect meanwhile: it keeps
    /// its place at the end, so Apple gets the whole list.
    @Test func anOrderNamesEveryPromotion() {
        let order = PromotedOrderWrite(appID: "app1", owners: [Data.annual, Data.monthly])
        let ids = order.ids(among: [Data.promotion(Data.lifetime), Data.promotion(Data.annual)])
        #expect(ids == ["promotion.s-annual", "promotion.p-lifetime"])
    }

    @Test func aStopThatsGoneAlreadyIsDone() async throws {
        try await PromotedPurchaseRemoval(promotionID: "gone").send(via: FakePromotedStore())
    }
}
