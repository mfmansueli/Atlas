//
//  WelcomeStageTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Welcome → Connect → what an own key can't do → who writes suggestions.
@Suite("WelcomeStage")
struct WelcomeStageTests {
    private let check = KeyAccessCheck(appCount: 3, milliseconds: 120, salesAccess: .notAllowed, date: Date(timeIntervalSince1970: 0))

    @Test func welcomeFirstUnlessTheKeysCouldNotBeRead() {
        #expect(WelcomeStage.initial(hasNotice: false) == .welcome)
        #expect(WelcomeStage.initial(hasNotice: true) == .connect)
    }

    @Test func onlyAnOwnKeyHasLimitsToSay() {
        #expect(WelcomeStage.next(after: ConnectedKey(kind: .team, check: check)) == .writer)
        #expect(WelcomeStage.next(after: ConnectedKey(kind: .individual, check: check)) == .limits(check))
    }
}
