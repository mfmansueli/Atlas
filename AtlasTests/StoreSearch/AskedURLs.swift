//
//  AskedURLs.swift
//  AtlasTests
//

import Foundation

/// The addresses a fake was asked for, in order.
final class AskedURLs: @unchecked Sendable {
    private let lock = NSLock()
    private var urls: [URL] = []

    func add(_ url: URL) { lock.withLock { urls.append(url) } }
    var all: [URL] { lock.withLock { urls } }
    var words: [String] { all.map(StoreSearchFixtures.term(of:)) }
}
