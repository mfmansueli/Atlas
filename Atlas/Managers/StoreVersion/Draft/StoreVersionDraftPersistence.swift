//
//  StoreVersionDraftPersistence.swift
//  Atlas
//

import Foundation

/// Where the next versions started on this Mac are kept between launches,
/// beside the queue with their changes. `FileStoreVersionDraftPersistence`
/// is the real one; tests and DEBUG scenes keep them in memory (pass nil).
protocol StoreVersionDraftPersistence: Sendable {
    func load() throws -> [StoreVersionDraft]
    func save(_ drafts: [StoreVersionDraft]) throws
}
