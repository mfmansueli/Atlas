//
//  AnalyticsDataset+MissingDays.swift
//  Atlas
//

import Foundation

extension AnalyticsDataset {
    /// Days without a single store-page row where the app's usual traffic
    /// says there should have been some: Apple's file for them never came.
    /// A count over a period leaves these days out; an app shown twice a
    /// week keeps its empty days as zeros.
    var missingEngagementDays: Set<AnalyticsDay> {
        EngagementFact.missingDays(engagement + leftOutEngagement)
    }
}
