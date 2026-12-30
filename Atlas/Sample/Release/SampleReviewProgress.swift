//
//  SampleReviewProgress.swift
//  Atlas
//

import Foundation

/// Where a page or an event is in the sample's App Review.
enum SampleReviewProgress: Hashable, Sendable {
    case waiting
    case inReview
    case approved
    case rejected
}
