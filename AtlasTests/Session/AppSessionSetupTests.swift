//
//  AppSessionSetupTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The first run's steps after Connect, and what an own key's account says.
@MainActor
@Suite("AppSession · setup")
struct AppSessionSetupTests {
    private func ownKey() -> AppStoreConnectCredentials {
        var credentials = TestKeys.credentials(keyID: "7QK2M8ZP1D")
        credentials.kind = .individual
        credentials.issuerID = ""
        return credentials
    }

    @Test func theMainWindowWaitsForTheLastStep() throws {
        let session = AppSession(store: FakeCredentialsStore())
        try session.connect(ownKey(), continuesSetup: true)
        #expect(session.isSettingUp)
        #expect(session.credentials != nil)
        session.finishSetup()
        #expect(!session.isSettingUp)
        #expect(session.firstSyncKeyID == "7QK2M8ZP1D")
    }

    @Test func backFromTheStepsForgetsTheNewKey() throws {
        let store = FakeCredentialsStore()
        let session = AppSession(store: store)
        try session.connect(ownKey(), continuesSetup: true)
        try session.cancelFirstSync()
        #expect(!session.isSettingUp)
        #expect(session.keys.isEmpty)
        #expect(store.stored.isEmpty)
    }

    @Test func connectingElsewhereSkipsTheSteps() throws {
        let session = AppSession(store: FakeCredentialsStore())
        try session.connect(TestKeys.credentials())
        #expect(!session.isSettingUp)
    }

    @Test func theAccountSaysWhoseKeyItIs() {
        let session = AppSession(store: FakeCredentialsStore(stored: [TestKeys.credentials(), ownKey()]))
        #expect(session.accounts.map(\.keyKind) == [.team, .individual])
        #expect(session.accounts.map(\.role) == ["Team key", "Your own key"])
    }

    @Test func addATeamKeyOpensTheSheetOnATeamKey() {
        let session = AppSession(store: FakeCredentialsStore(stored: [ownKey()]))
        session.addTeamKey()
        #expect(session.isAddingKey)
        #expect(session.addingKeyKind == .team)
    }
}
