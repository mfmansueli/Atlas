//
//  SampleReviewAnswer.swift
//  Atlas
//

import Foundation

/// App Review's answer in the Sample App, chosen by the person: nobody at
/// Apple gets the submission (README-DS §29).
enum SampleReviewAnswer: Hashable, Sendable {
    case rejection
    case approval
}
