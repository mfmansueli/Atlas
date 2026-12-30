//
//  SampleStageTrait.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// Gives a test a stage of its own: it can open the Sample App without
/// moving the dates of the tests that run beside it.
struct SampleStageTrait: SuiteTrait, TestTrait, TestScoping {
    var isRecursive: Bool { true }

    func provideScope(for _: Test, testCase _: Test.Case?, performing function: @Sendable () async throws -> Void) async throws {
        try await SampleStage.$place.withValue(SampleStage.Place()) { try await function() }
    }
}

extension Trait where Self == SampleStageTrait {
    static var sampleStage: Self { Self() }
}
