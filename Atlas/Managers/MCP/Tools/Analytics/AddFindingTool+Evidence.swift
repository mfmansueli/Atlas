//
//  AddFindingTool+Evidence.swift
//  Atlas
//

import Foundation

// How sure a finding is, and its evidence counted again: the stored counts
// set the confidence meter's bars, never the assistant's word alone.
extension AddFindingTool {
    /// The `sureness` the assistant gave; nil when left out.
    static func givenSureness(_ arguments: MCPToolArguments) throws -> HowSure? {
        guard let given = try arguments.optionalString("sureness") else { return nil }
        return switch given {
        case "sure": .sure
        case "fairlySure": .fairlySure
        // "rough" is the older name.
        case "notVerySure", "rough": .notVerySure
        default: throw MCPToolError.invalidArgument(name: "sureness", expected: "sure, fairlySure or notVerySure")
        }
    }

    /// How sure the finding shows: the weakest the stored counts earn,
    /// lower still when the assistant says so; Not very sure without
    /// either.
    static func sureness(given: HowSure?, recounts: [FindingRecount]) -> HowSure {
        let earned = recounts.compactMap(\.bars).min().flatMap(HowSure.init(rawValue:))
        return [given, earned].compactMap(\.self).min() ?? .notVerySure
    }

    /// "sure", "fairlySure" or "notVerySure", as the tool's result says it.
    static func surenessName(_ sureness: HowSure) -> String {
        switch sureness {
        case .sure: "sure"
        case .fairlySure: "fairlySure"
        case .notVerySure: "notVerySure"
        }
    }

    /// The assistant's howSure, or the checked counts when it gave none.
    static func surenessDetail(_ howSure: String, recounts: [FindingRecount]) -> String {
        guard howSure.isEmpty else { return howSure }
        return recounts.map(\.summary).joined(separator: "; ")
    }

    /// Refused with every reason, and what Atlas counted, so the assistant
    /// can read the slice again and resend.
    static func refused(_ problems: [String], recounts: [FindingRecount], target: String) -> MCPToolOutcome {
        let result: JSONValue = [
            "status": "refused",
            "reason": .string(problems.joined(separator: " ")),
            "reasons": .array(problems.map(JSONValue.string)),
            "checked": .array(recounts.map(json)),
        ]
        return MCPToolOutcome(
            result: result, isError: false, logLines: [MCPToolOutcome.LogLine(target: target, outcome: .refused, reason: problems.joined(separator: " "))]
        )
    }

    static func json(_ recount: FindingRecount) -> JSONValue {
        let given = recount.evidence.count
        var object: [String: JSONValue] = [
            "metric": .string(recount.evidence.metric.rawValue),
            "scope": .string(recount.evidence.scope),
            "given": recount.evidence.total.map { total -> JSONValue in ["count": .int(given), "total": .int(total)] } ?? .int(given),
            "matches": .bool(recount.problems.isEmpty),
        ]
        if let period = recount.period { object["period"] = AnalyticsMCPJSON.period(period) }
        if let count = recount.storedCount {
            object["atlas"] = recount.storedTotal.map { total -> JSONValue in ["count": .int(count), "total": .int(total)] } ?? .int(count)
        }
        if let rate = recount.rate { object["rate"] = AnalyticsMCPJSON.rate(rate) }
        return .object(object)
    }
}
