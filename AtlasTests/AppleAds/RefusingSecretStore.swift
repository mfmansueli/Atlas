//
//  RefusingSecretStore.swift
//  AtlasTests
//

import Foundation
@testable import Atlas

/// A Keychain that's locked: it gives what it's told to have, and keeps and
/// deletes nothing.
final class RefusingSecretStore: SecretStore {
    struct Locked: Error {}

    private let kept: any SecretStore

    init(having kept: any SecretStore = InMemorySecretStore()) {
        self.kept = kept
    }

    func secret(named name: String) throws -> String? { try kept.secret(named: name) }
    func setSecret(_: String?, named _: String) throws { throw Locked() }
    func removeAll() throws { throw Locked() }
}
