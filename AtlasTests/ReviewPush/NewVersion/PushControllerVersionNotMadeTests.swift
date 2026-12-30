//
//  PushControllerVersionNotMadeTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// When the next version isn't created, or App Store Connect has one by
/// then: nothing of it is lost, nothing is created twice, and a version
/// that can't change is never written to.
@MainActor
@Suite("Push a new version that isn't made")
struct PushControllerVersionNotMadeTests {
    private typealias Fixtures = NewVersionPushFixtures

    private let queue = ChangeQueue()
    private static let refusal = AppStoreConnectError.rejected(statusCode: 409, code: "ENTITY_ERROR.ATTRIBUTE.INVALID", detail: "Version is invalid.")
    private static let nothingThere = [Fixtures.lookup.numberPath: Fixtures.none, Fixtures.lookup.preparedPath: Fixtures.none]

    private func status(_ id: PendingChange.ID, in controller: PushController) -> PushItemStatus? {
        controller.items.first { $0.id == id }?.status
    }

    @Test func whenItIsntCreatedItsTextsArentSent() async {
        queue.upsert(contentsOf: [Fixtures.whatsNew, Fixtures.localized("keywords", "diary,mood")])
        let transport = FakePushTransport(createFailures: [Fixtures.createPath: Self.refusal], remote: Self.nothingThere)
        let controller = await Fixtures.push(queue, via: transport)
        #expect(controller.doneCount == 0)
        #expect(controller.failedCount == 1, "Only the version failed")
        #expect(controller.totalCount == 3, "What failed is counted")
        #expect(status("text.whatsNew", in: controller) == Fixtures.waits)
        #expect(status("text.keywords", in: controller) == Fixtures.waits)
        #expect(transport.sent.map(\.path) == [Fixtures.createPath])
        #expect(queue.changes.map(\.id) == [Fixtures.creation.id, "text.whatsNew", "text.keywords"])
        #expect(queue.draft(for: "app1", platform: "IOS")?.isCreated == false)
    }

    /// Retry Failed creates it, then sends what waited for it.
    @Test func aRetrySendsTheTextsThatWaited() async {
        queue.upsert(Fixtures.whatsNew)
        let controller = await Fixtures.push(
            queue, via: FakePushTransport(createFailures: [Fixtures.createPath: Self.refusal], remote: Self.nothingThere)
        )
        let transport = FakePushTransport(remote: [Fixtures.localizations(): Fixtures.english], responses: Fixtures.created)
        controller.transport = transport
        controller.retryFailed()
        await controller.waitUntilFinished()
        #expect(controller.doneCount == 1)
        #expect(transport.sent.map(\.path) == [Fixtures.createPath, "/v1/appStoreVersionLocalizations/loc-en"])
        #expect(queue.changes.isEmpty)
        theNextReadEndsTheDraft()
    }

    /// The draft of a version a push made stays until App Store Connect's
    /// list is read: it's what tells the Store Page to read it.
    private func theNextReadEndsTheDraft() {
        #expect(queue.draft(for: "app1", platform: "IOS")?.isCreated == true)
        queue.draftWasCreated(for: "app1", platform: "IOS", as: "2.0")
        #expect(queue.drafts.isEmpty)
    }

    /// The version was made and a text wasn't taken: the next push writes to
    /// the version that's there, also after Atlas quit in between.
    @Test func theNextPushDoesntCreateItAgain() async {
        queue.upsert(contentsOf: [Fixtures.whatsNew, Fixtures.localized("keywords", "diary,mood")])
        let first = FakePushTransport(
            failures: ["/v1/appStoreVersionLocalizations/": Self.refusal], remote: [Fixtures.localizations(): Fixtures.english], responses: Fixtures.created
        )
        let controller = await Fixtures.push(queue, via: first)
        #expect(controller.doneCount == 0)
        #expect(controller.failedCount == 2)
        #expect(queue.changes.map(\.id) == ["text.whatsNew", "text.keywords"])
        #expect(queue.draft(for: "app1", platform: "IOS")?.isCreated == true)

        // A new controller knows nothing of the first push, like after a relaunch.
        let second = FakePushTransport(remote: [
            Fixtures.lookup.numberPath: Fixtures.listed(), Fixtures.localizations(): Fixtures.english,
        ])
        let next = await Fixtures.push(queue, via: second)
        #expect(next.doneCount == 2)
        #expect(!second.sent.contains { $0.method == .post })
        #expect(second.sent.allSatisfy { $0.path == "/v1/appStoreVersionLocalizations/loc-en" })
        #expect(queue.changes.isEmpty)
        theNextReadEndsTheDraft()
    }

    /// A version an earlier push made that isn't listed: its texts wait.
    @Test func notThereYetItWaitsInTheQueue() async {
        queue.upsert(Fixtures.whatsNew)
        queue.remove(pushed: Fixtures.creation.id)
        let transport = FakePushTransport(remote: Self.nothingThere)
        let controller = await Fixtures.push(queue, via: transport)
        #expect(controller.doneCount == 0)
        #expect(controller.failedCount == 0)
        #expect(queue.changes.map(\.id) == ["text.whatsNew"])
        #expect(transport.sent.isEmpty)
    }

    // MARK: - App Store Connect has one by then

    /// Someone started 2.1 there: there's only ever one, so it's used.
    @Test func aVersionWithAnotherNumberIsUsed() async {
        queue.upsert(Fixtures.whatsNew)
        let transport = FakePushTransport(
            createFailures: [Fixtures.createPath: Fixtures.duplicate],
            remote: [
                Fixtures.lookup.numberPath: Fixtures.none, Fixtures.lookup.preparedPath: Fixtures.listed("2.1", id: "ver21"),
                Fixtures.localizations(of: "ver21"): Fixtures.english,
            ]
        )
        let controller = await Fixtures.push(queue, via: transport)
        #expect(controller.doneCount == 1)
        #expect(transport.sent.map(\.path) == [Fixtures.createPath, "/v1/appStoreVersionLocalizations/loc-en"])
        #expect(queue.changes.isEmpty)
    }

    /// Its page may have a text someone wrote there: it isn't replaced
    /// without asking.
    @Test func aTextSomeoneWroteThereIsAConflict() async {
        queue.upsert(Fixtures.whatsNew)
        let theirs = Data(#"{"data":{"id":"loc-en","attributes":{"whatsNew":"Theirs"}}}"#.utf8)
        let transport = FakePushTransport(
            createFailures: [Fixtures.createPath: Fixtures.duplicate],
            remote: [
                Fixtures.lookup.numberPath: Fixtures.listed(), Fixtures.localizations(): Fixtures.english,
                "/v1/appStoreVersionLocalizations/loc-en": theirs,
            ]
        )
        let controller = await Fixtures.push(queue, via: transport)
        #expect(status("text.whatsNew", in: controller) == .conflict)
        #expect(transport.sent.map(\.path) == [Fixtures.createPath])
        #expect(queue.change(id: "text.whatsNew")?.remoteConflict?.remoteRawValue == "Theirs")
    }

    /// The same for its copyright, also for one queued before Atlas gave
    /// a next version's values a check.
    @Test(arguments: [true, false])
    func aCopyrightSomeoneWroteThereIsAConflict(hasCheck: Bool) async throws {
        let version = Fixtures.queued
        let builder = AppInformationChangeBuilder(
            appID: "app1", ids: AppInformationResourceIDs(appID: "app1", appInfoID: version.appInfoToken, versionID: version.versionToken),
            versionString: version.versionString
        )
        var copyright = try version.tie(#require(builder.copyrightChange(from: "© 2026 Northpier", to: "© 2027 Northpier")))
        if !hasCheck { copyright.conflictCheck = nil }
        queue.upsert(copyright)
        let transport = FakePushTransport(
            createFailures: [Fixtures.createPath: Fixtures.duplicate],
            remote: [
                Fixtures.lookup.numberPath: Fixtures.listed(),
                "/v1/appStoreVersions/ver9?fields[appStoreVersions]=copyright": Data(#"{"data":{"id":"ver9","attributes":{"copyright":"Theirs"}}}"#.utf8),
            ]
        )
        let controller = await Fixtures.push(queue, via: transport)
        #expect(status(copyright.id, in: controller) == .conflict)
        #expect(transport.sent.map(\.path) == [Fixtures.createPath])
        #expect(queue.change(id: copyright.id)?.remoteConflict?.remoteRawValue == "Theirs")
    }

    @Test func aVersionWithAppleIsntWrittenTo() async {
        queue.upsert(Fixtures.whatsNew)
        let transport = FakePushTransport(
            createFailures: [Fixtures.createPath: Fixtures.duplicate],
            remote: [Fixtures.lookup.numberPath: Fixtures.none, Fixtures.lookup.preparedPath: Fixtures.listed("2.1", state: "IN_REVIEW")]
        )
        let controller = await Fixtures.push(queue, via: transport)
        #expect(controller.failedCount == 0, "Nothing the person can fix")
        #expect(status(Fixtures.creation.id, in: controller) == .notSent(StoreVersionDraftRules.lockedReason("2.1")))
        #expect(status("text.whatsNew", in: controller) == Fixtures.waits)
        #expect(transport.sent.map(\.path) == [Fixtures.createPath])
        #expect(queue.changes.count == 2)
    }

    @Test func aNumberThatIsOutAsksForAnother() async {
        queue.upsert(Fixtures.whatsNew)
        let transport = FakePushTransport(
            createFailures: [Fixtures.createPath: Fixtures.duplicate],
            remote: [Fixtures.lookup.numberPath: Fixtures.listed(state: "READY_FOR_DISTRIBUTION")]
        )
        let controller = await Fixtures.push(queue, via: transport)
        #expect(status(Fixtures.creation.id, in: controller) == .failed("Version 2.0 is already out. Give the next version another number."))
        #expect(transport.sent.map(\.path) == [Fixtures.createPath])
        #expect(queue.changes.count == 2)
    }
}
