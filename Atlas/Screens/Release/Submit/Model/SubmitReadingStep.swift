//
//  SubmitReadingStep.swift
//  Atlas
//

import Foundation

/// What the Submit sheet reads before its first list, each ticked as it's
/// done: real reads, counted ("3 of 7"), never time.
enum SubmitReadingStep: Int, Hashable, Sendable, CaseIterable, Identifiable {
    case version
    case questions
    case events
    case submissions
    case purchases
    case pages
    case extras

    /// The ones that come with the review's read.
    static let ofReview = Set(ReviewReadingStep.allCases.map(SubmitReadingStep.init))

    var id: Self { self }

    init(_ step: ReviewReadingStep) {
        switch step {
        case .submissions: self = .submissions
        case .purchases: self = .purchases
        case .pages: self = .pages
        case .extras: self = .extras
        }
    }

    var title: String {
        switch self {
        case .version: String(localized: "Version and build", comment: "kind:progress-step · Submit sheet, what it’s reading")
        case .questions: String(localized: "Age rating and compliance", comment: "kind:progress-step · Submit sheet, what it’s reading")
        case .events: String(localized: "In-App Events")
        case .submissions: String(localized: "What Apple already has", comment: "kind:progress-step · Submit sheet, what it’s reading")
        case .purchases: String(localized: "Subscriptions and purchases", comment: "kind:progress-step · Submit sheet, what it’s reading")
        case .pages: String(localized: "Product pages and page tests", comment: "kind:progress-step · Submit sheet, what it’s reading")
        case .extras: String(localized: "Artwork and messages", comment: "kind:progress-step · Submit sheet, what it’s reading")
        }
    }

    /// "3 of 7", under the bar.
    static func count(_ done: Set<Self>) -> String {
        String(localized: "\(done.count) of \(allCases.count)", comment: "kind:progress-step")
    }
}
