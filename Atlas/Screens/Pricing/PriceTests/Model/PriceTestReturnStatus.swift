//
//  PriceTestReturnStatus.swift
//  Atlas
//

import Foundation

/// What a test's card says about the old prices.
enum PriceTestReturnStatus: String, Hashable, Sendable {
    /// App Store Connect has them for their day, or they're back.
    case scheduled
    /// Atlas adds them to Review & Push once the test price has started.
    case soon
    /// They wait in Review & Push.
    case inReview
    /// They left Review & Push without a push: the test price stays.
    case missing

    /// The person has to push, or the test price stays.
    var needsPerson: Bool { self == .inReview || self == .missing }

    @MainActor
    init(of test: PriceTest, in queue: ChangeQueue) {
        self = switch test.wayBack {
        case nil, .scheduled: .scheduled
        case .waiting: .soon
        case .offered: queue.change(id: PriceTestChanges.changeID(.comeBack, testID: test.id)) == nil ? .missing : .inReview
        }
    }
}
