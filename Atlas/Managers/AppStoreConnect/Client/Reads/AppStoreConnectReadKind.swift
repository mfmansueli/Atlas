//
//  AppStoreConnectReadKind.swift
//  Atlas
//

import Foundation

/// How fresh the answer to a read (`GET`) has to be. Only `.shared` is
/// ever kept, so a read that says nothing special always asks Apple.
enum AppStoreConnectReadKind: Hashable, Sendable {
    /// What a push reads before and after it writes, its conflict check
    /// first: always its own request, never the answer to a section's.
    case push
    /// What a section shows. The same read asked while this one is on its
    /// way waits for the same answer.
    case section
    /// Something several sections show: the app's versions, its app infos
    /// and their texts, its age rating and countries, its products and
    /// their prices, each language's screenshots. Apple's answer is kept a
    /// moment for the clients that take one
    /// (`AppStoreConnectClient.sharingReads`).
    case shared
}
