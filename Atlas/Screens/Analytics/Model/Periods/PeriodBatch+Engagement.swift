//
//  PeriodBatch+Engagement.swift
//  Atlas
//

import Foundation

extension PeriodBatch {
    /// A funnel report's file, kept by what its Detailed variant is read
    /// for: the page and where people came from, not the country or device.
    static func engagement(
        _ instanceID: String, kind: EngagementReportKind, granularity: ReportGranularity, processing: AnalyticsDay, facts: [EngagementFact]
    ) -> PeriodBatch {
        let byPage = facts.map { fact in
            var fact = fact
            fact.territory = ""
            fact.device = ""
            return fact
        }
        return PeriodBatch(
            instanceID: instanceID, granularity: granularity, processing: processing, content: .engagement(kind, EngagementFact.merged(byPage))
        )
    }
}
