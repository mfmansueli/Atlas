//
//  PageTestStage.swift
//  Atlas
//

import Foundation

/// Where the app's page test is.
enum PageTestStage: Hashable, Sendable {
    /// No test at Apple: one can be prepared on this Mac.
    case preparing
    /// A test at Apple that isn't running: a draft, with App Review,
    /// approved or refused.
    case waiting(PageTestAtApple)
    case running(PageTestAtApple)
    /// A version is on the page, and the test is over.
    case used(PageTestAtApple, PageTestVersionAtApple)

    /// How long a finished test whose version was used is still shown.
    static let showsUsedFor: TimeInterval = 30 * 24 * 3600

    /// `closed` is the finished test the person left with New Page Test.
    init(_ test: PageTestAtApple?, closed: String? = nil, today: Date = .now) {
        guard let test else {
            self = .preparing
            return
        }
        if let used = test.usedVersion, let date = used.treatment.promotedDate {
            self = test.experiment.id == closed || today.timeIntervalSince(date) > Self.showsUsedFor ? .preparing : .used(test, used)
        } else if test.experiment.isFinished {
            self = .preparing
        } else {
            self = test.isRunning ? .running(test) : .waiting(test)
        }
    }

    var test: PageTestAtApple? {
        switch self {
        case .preparing: nil
        case let .waiting(test), let .running(test), let .used(test, _): test
        }
    }
}
