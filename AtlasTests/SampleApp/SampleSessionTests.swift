//
//  SampleSessionTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Getting in and out of the Sample App: leaving never asks and keeps what
/// was changed, Start Over has Undo, and connecting covers it until the key
/// is saved.
@MainActor
@Suite("Sample App · session", .sampleStage)
struct SampleSessionTests {
    private func session(defaults: UserDefaults? = nil) -> SampleSession {
        SampleSession(folder: SampleFolder(root: nil), defaults: defaults)
    }

    private func change(_ id: String = "test.change") -> PendingChange {
        PendingChange(
            id: id, appID: SampleApps.AppID.lumen, section: .storePage, group: "Store Page", title: "Subtitle", oldValue: "a", newValue: "b", requests: []
        )
    }

    @Test func leavingKeepsWhatWasChanged() throws {
        let session = session()
        session.open()
        #expect(session.isShown)
        #expect(SampleStage.isOpen)
        let workspace = try #require(session.workspace)
        workspace.changes.upsert(change())

        session.close()
        #expect(!session.isOpen)
        #expect(!SampleStage.isOpen)

        session.open()
        #expect(session.workspace === workspace)
        #expect(session.workspace?.changes.change(id: "test.change") != nil)
    }

    @Test func startOverHasUndo() throws {
        let session = session()
        session.open()
        let first = try #require(session.workspace)
        first.changes.upsert(change())

        session.startOver()
        let fresh = try #require(session.workspace)
        #expect(fresh !== first)
        #expect(fresh.changes.change(id: "test.change") == nil)
        #expect(fresh.greeting?.message.text == SampleText.startedOver)
        #expect(fresh.greeting?.undoesStartOver == true)

        session.undoStartOver()
        #expect(session.workspace === first)
        session.undoStartOver()
        #expect(session.workspace === first, "Undo works once")
    }

    @Test func connectingCoversTheSampleAndBackReturnsToIt() {
        let session = session()
        session.connectAccount()
        #expect(!session.isConnecting, "Nothing to cover")
        session.open()
        session.connectAccount()
        #expect(session.isOpen)
        #expect(!session.isShown)
        session.backToSample()
        #expect(session.isShown)
    }

    @Test func withoutAnAccountItOpensAgainAtLaunch() throws {
        let name = "SampleSession.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        session(defaults: defaults).open()

        let withAccount = session(defaults: defaults)
        withAccount.restore(hasAccount: true)
        #expect(!withAccount.isOpen)

        let without = session(defaults: defaults)
        without.restore(hasAccount: false)
        #expect(without.isOpen)
        without.close()

        let closed = session(defaults: defaults)
        closed.restore(hasAccount: false)
        #expect(!closed.isOpen, "Closed before quitting: Welcome shows")
    }
}
