//
//  InMemorySuggestionArchive.swift
//  AtlasTests
//

import Foundation
import Synchronization
@testable import Atlas

/// The suggestions kept between two stores of a test, as the file keeps them
/// between launches.
final class InMemorySuggestionArchive: FieldSuggestionPersistence {
    private let archive = Mutex(FieldSuggestionArchive())

    func load() throws -> FieldSuggestionArchive {
        archive.withLock { $0 }
    }

    func save(_ archive: FieldSuggestionArchive) throws {
        self.archive.withLock { $0 = archive }
    }
}
