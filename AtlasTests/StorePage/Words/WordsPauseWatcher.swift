//
//  WordsPauseWatcher.swift
//  AtlasTests
//

@testable import Atlas

/// Notes what Check Words says each time its reading waits.
@MainActor
final class WordsPauseWatcher {
    weak var model: WordsViewModel?
    private(set) var pauses: [WordsPause?] = []

    func look() { pauses.append(model?.pause) }
}
