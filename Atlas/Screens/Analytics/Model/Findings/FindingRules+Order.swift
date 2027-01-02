//
//  FindingRules+Order.swift
//  Atlas
//

import Foundation

/// The order of Atlas's own findings: what stops or breaks the app first,
/// then the largest size, then the ones without a size, as the rules give
/// them.
extension FindingRules {
    /// The findings in order, each size shown as the last of its numbers.
    /// `totals` are the app's own counts, whose rates put every size in the
    /// same unit.
    static func ordered(_ findings: [AnalyticsFinding], at totals: FunnelTotals) -> [AnalyticsFinding] {
        findings.map { sized($0, at: totals) }.enumerated().sorted { lhs, rhs in
            let breaks = (lhs.element.isBreaking, rhs.element.isBreaking)
            if breaks.0 != breaks.1 { return breaks.0 }
            let gains = (lhs.element.gain ?? 0, rhs.element.gain ?? 0)
            return gains.0 == gains.1 ? lhs.offset < rhs.offset : gains.0 > gains.1
        }
        .map(\.element)
    }

    private static func sized(_ finding: AnalyticsFinding, at totals: FunnelTotals) -> AnalyticsFinding {
        guard let size = finding.size else { return finding }
        var finding = finding
        finding.numbers.append(size.number)
        finding.gain = size.downloads(at: totals)
        return finding
    }
}
