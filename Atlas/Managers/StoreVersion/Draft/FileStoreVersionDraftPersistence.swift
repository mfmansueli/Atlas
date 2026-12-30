//
//  FileStoreVersionDraftPersistence.swift
//  Atlas
//

import Foundation

/// Keeps the next versions started on this Mac as JSON in Application
/// Support (`StoreVersionDrafts.json`), next to the pending changes.
struct FileStoreVersionDraftPersistence: StoreVersionDraftPersistence {
    var url: URL = Self.defaultURL

    static var defaultURL: URL {
        URL.applicationSupportDirectory.appending(path: "StoreVersionDrafts.json")
    }

    func load() throws -> [StoreVersionDraft] {
        guard FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) else { return [] }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode([StoreVersionDraft].self, from: Data(contentsOf: url))
    }

    func save(_ drafts: [StoreVersionDraft]) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        try encoder.encode(drafts).write(to: url, options: .atomic)
    }
}
