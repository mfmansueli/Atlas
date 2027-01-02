//
//  RefreshSectionWatchTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// A Refresh gives up on a section that never says it finished, but not on
/// one that waits for Apple to take requests again.
@MainActor
@Suite("Refresh · giving up on a section")
struct RefreshSectionWatchTests {
    private func models() -> WorkspaceSectionModels {
        let models = WorkspaceSectionModels()
        _ = models.models(for: "1")
        return models
    }

    @Test func itGivesUpOnASectionThatNeverSays() async {
        var looks = 0
        let message = await RefreshSectionWatch.wait(
            for: .overview, of: "1", in: models(), refreshCount: 1, timeout: .milliseconds(1)
        ) {
            looks += 1
            return false
        }
        #expect(message == nil)
        #expect(looks <= 2, "Once before it reads, once before it gives up")
    }

    @Test func aWaitForAppleDoesntCount() async {
        let models = models()
        var looks = 0
        _ = await RefreshSectionWatch.wait(
            for: .overview, of: "1", in: models, refreshCount: 1, timeout: .milliseconds(300)
        ) {
            looks += 1
            if looks == 3 { models.models(for: "1").didLoad(.overview, refreshCount: 1) }
            return true
        }
        #expect(looks == 3)
    }
}
