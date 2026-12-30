//
//  SampleProMarksTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Everything of Pro is open in the Sample App, and the marks show what the
/// person's own plan doesn't have.
@MainActor
@Suite("Sample App · PRO marks")
struct SampleProMarksTests {
    private let sample = ProGate(entitlements: Entitlements(store: FakeProStore(), override: true))

    @Test func inFreeTheMarksShowAndNothingIsBlocked() {
        sample.ownPlan = ProGate(entitlements: Entitlements(store: FakeProStore()))
        #expect(!sample.isFree)
        #expect(sample.showsMarks)
        var ran = false
        sample.require(.autopilot) { ran = true }
        #expect(ran)
        #expect(sample.paywall == nil)
    }

    @Test func withProThereAreNoMarks() {
        sample.ownPlan = ProGate(entitlements: Entitlements(store: FakeProStore(), override: true))
        #expect(!sample.showsMarks)
        sample.ownPlan = nil
        #expect(!sample.showsMarks)
    }
}
