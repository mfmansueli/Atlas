//
//  WhatsNewVersionReplacingTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Fix All changes the version number in What's New and nothing else.
@Suite("WhatsNewVersionMention · replacing")
struct WhatsNewVersionReplacingTests {
    @Test(arguments: [
        ("New in 1.2.1: calmer mornings.", "New in 1.2.2: calmer mornings."),
        ("Alba 1.2.1.", "Alba 1.2.2."),
        ("v1.2.1 · 1.2.1", "v1.2.2 · 1.2.2"),
        ("バージョン1.2.1の新機能", "バージョン1.2.2の新機能"),
        ("11.2.1 and 1.2.10 and 1.2.1.4", "11.2.1 and 1.2.10 and 1.2.1.4"),
        ("No version here", "No version here"),
    ])
    func onlyTheVersionChanges(_ text: String, _ expected: String) {
        #expect(WhatsNewVersionMention.replacing("1.2.1", with: "1.2.2", in: text) == expected)
    }
}
