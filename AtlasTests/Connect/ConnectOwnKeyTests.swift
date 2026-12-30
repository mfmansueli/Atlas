//
//  ConnectOwnKeyTests.swift
//  AtlasTests
//

import CryptoKit
import Foundation
import Testing
@testable import Atlas

/// "My own key" on Connect: the file is enough, and what the key is goes
/// with it to the check, the account and the next step.
@MainActor
@Suite("Connect · own key")
struct ConnectOwnKeyTests {
    private let checker = FakeKeyChecker()
    private let key = ImportedPrivateKey(fileName: "AuthKey_2X9R4HXF34.p8", pem: P256.Signing.PrivateKey().pemRepresentation)

    private func model(_ kind: AppStoreConnectKeyKind? = .individual, defaults: UserDefaults? = nil) -> ConnectViewModel {
        ConnectViewModel(checker: checker, keyKind: kind, defaults: defaults) { _, _ in }
    }

    @Test func theFileIsEnough() {
        let vm = model()
        #expect(!vm.canConnect)
        vm.importKey(key)
        #expect(vm.canConnect)
        vm.keyKind = .team
        #expect(!vm.canConnect, "A team key still needs its Issuer ID")
    }

    @Test func itConnectsAsAnOwnKey() async {
        let vm = model()
        vm.importKey(key)
        await vm.connect()
        #expect(checker.checked.first?.kind == .individual)
        #expect(checker.checked.first?.issuerID.isEmpty == true)
        #expect(vm.connected == ConnectedKey(kind: .individual, check: checker.result))
    }

    @Test func itAlwaysHasItsCard() {
        #expect(model(.team).foundFileState == nil)
        let vm = model()
        #expect(vm.foundFileState == .missing)
        #expect(!vm.showsKeyIDField, "The steps to make one come first")
        vm.offer(.found(FoundKeyFile(key: key)))
        #expect(vm.foundFileState == .found)
    }

    /// The refused file comes back when the kind was the mistake.
    @Test func changingTheKindForgetsTheLastAnswer() async {
        let vm = model()
        vm.importKey(key)
        checker.error = AppStoreConnectError.forbidden(detail: nil)
        await vm.connect()
        #expect(vm.failure == .roleTooLow)
        #expect(vm.privateKey == nil)
        vm.keyKind = .team
        #expect(vm.failure == nil)
        #expect(vm.privateKey == key)
        #expect(vm.connected == nil)
    }

    @Test func theChoiceIsRemembered() throws {
        let name = "ConnectOwnKeyTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        #expect(model(nil, defaults: defaults).keyKind == .team)
        model(nil, defaults: defaults).keyKind = .individual
        #expect(model(nil, defaults: defaults).keyKind == .individual)
        // "Add a Team Key…" asks for a team key whatever was chosen.
        #expect(model(.team, defaults: defaults).keyKind == .team)
    }
}
