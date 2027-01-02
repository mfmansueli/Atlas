//
//  ReviewRiskLedgerEntry.swift
//  Atlas
//

import Foundation

/// What Atlas keeps about one app's App Review risks between launches:
/// what the person dismissed, what an assistant confirmed or cleared in
/// the project, and the last report, so the Overview, the Submit sheet
/// and Look for Improvements don't need to check again to show it.
struct ReviewRiskLedgerEntry: Codable, Hashable, Sendable {
    /// Risk ID → when the person dismissed it.
    var dismissed: [String: Date] = [:]
    /// Risk ID → the risk an assistant confirmed.
    var reported: [String: ReviewRisk] = [:]
    /// Risk ID → an assistant's word that it isn't there.
    var cleared: [String: ReviewRiskVerdict] = [:]
    var lastReport: ReviewRiskReport?
    /// What waited in Review & Push when the last report was made
    /// (`ReviewRiskQueueStamp`); nil when that isn't known: a report saved
    /// before it was kept, or a canned one.
    var queueStamp: String?

    init() {}

    /// Whether `other` has the same words of the person and assistants, so
    /// a report made with one is right for the other.
    func hasSameVerdicts(as other: ReviewRiskLedgerEntry) -> Bool {
        dismissed == other.dismissed && reported == other.reported && cleared == other.cleared
    }

    /// Every field is optional when decoding, so entries saved before a
    /// field existed still load.
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        dismissed = try container.decodeIfPresent([String: Date].self, forKey: .dismissed) ?? [:]
        reported = try container.decodeIfPresent([String: ReviewRisk].self, forKey: .reported) ?? [:]
        cleared = try container.decodeIfPresent([String: ReviewRiskVerdict].self, forKey: .cleared) ?? [:]
        lastReport = try container.decodeIfPresent(ReviewRiskReport.self, forKey: .lastReport)
        queueStamp = try container.decodeIfPresent(String.self, forKey: .queueStamp)
    }
}
