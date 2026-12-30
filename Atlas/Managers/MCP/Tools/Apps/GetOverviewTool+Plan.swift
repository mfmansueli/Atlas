//
//  GetOverviewTool+Plan.swift
//  Atlas
//

import Foundation

/// `get_overview`'s `forAPlan` (board 99): what a grow plan starts from,
/// in one read: the funnel's headline for the last 28 days, what blocks
/// submitting the version being prepared, the pushed changes Analytics
/// still measures (a plan skips them), the plan the person has now and the
/// changes to the app's code still waiting for a build. A part Atlas can't
/// read says why instead.
extension GetOverviewTool {
    static let planDays = 28

    static func forAPlan(
        app: StoreApp, release: Result<ReleaseStatus?, any Error>, in context: MCPToolContext, analytics: AnalyticsStore, now _: Date
    ) async -> JSONValue {
        var object: [String: JSONValue] = [:]
        object["funnel"] = await funnel(app: app, in: context, analytics: analytics)
        object["submission"] = await submission(release, app: app, in: context)
        object["plan"] = plan(GrowPlanStore.shared.plan(for: app.id))
        let waiting = ChangeAppStore.shared.links(appID: app.id).filter { $0.phase != .failed && $0.phase != .stopped }
        if !waiting.isEmpty {
            object["appChanges"] = .array(waiting.map { link in
                ["title": .string(link.request.title), "branch": .string(link.branch), "state": .string(link.phase.rawValue)]
            })
        }
        return .object(object)
    }

    /// The funnel's headline and the changes it still measures.
    private static func funnel(app: StoreApp, in context: MCPToolContext, analytics: AnalyticsStore) async -> JSONValue {
        let loaded: AnalyticsMCPContext
        do {
            loaded = try await AnalyticsMCPContext.load(app: app.id, in: context.workspace, store: analytics)
        } catch {
            return ["error": .string(error.localizedDescription)]
        }
        let changes = ChangeLog.changes(for: app.id, in: context.workspace.pushHistory())
        var object: [String: JSONValue] = ["notes": .array(loaded.notes)]
        if let report = FunnelReport.make(loaded.dataset, days: planDays, changes: changes) {
            object["period"] = AnalyticsMCPJSON.period(report.period)
            object["headline"] = .string(report.callout.title)
            object["headlineText"] = .string(report.callout.text)
            object["impressionRate"] = AnalyticsMCPJSON.rate(report.impressionRate)
            object["totals"] = .object(AnalyticsMCPJSON.totals(report.totals))
        } else {
            object["headline"] = "No days of numbers yet."
        }
        let measuring = changes.compactMap { change -> JSONValue? in
            guard let result = ChangeResult.make(change, dataset: loaded.dataset, context: loaded.context),
                  case let .measuring(day, ends) = result.state else { return nil }
            return ["title": .string(change.title), "kind": .string(change.kind.rawValue), "day": .int(day), "ends": .string(ends.formatted(.iso8601))]
        }
        object["stillMeasuring"] = .array(measuring)
        return .object(object)
    }

    /// Where the version is, or why it couldn't be read.
    static func releaseStatus(_ app: StoreApp, in context: MCPToolContext) async -> Result<ReleaseStatus?, any Error> {
        do {
            return try await .success(context.workspace.services.release.status(for: app, platform: nil))
        } catch {
            return .failure(error)
        }
    }

    /// What blocks submitting the version being prepared.
    private static func submission(_ release: Result<ReleaseStatus?, any Error>, app: StoreApp, in context: MCPToolContext) async -> JSONValue {
        let status: ReleaseStatus?
        switch release {
        case let .success(read): status = read
        case let .failure(error): return ["error": .string(error.localizedDescription)]
        }
        guard let status else { return ["version": .null, "blockers": []] }
        if let draft = writtenDraft(after: status, app: app, in: context.workspace.changes) { return submission(of: draft) }
        let readiness = await MCPReleaseReadiness.load(for: status, app: app, in: context)
        let blockers = readiness.blockers(for: status)
        return [
            "version": .string(status.version.versionString),
            "blockers": .array(blockers.map(JSONValue.string)),
            "canSubmit": .bool(blockers.isEmpty),
        ]
    }

    /// The plan the person has now: each step and what they decided.
    static func plan(_ plan: GrowPlan?) -> JSONValue {
        guard let plan, !plan.isDismissed else { return .null }
        return [
            "checkOn": .string(ProposePlanTool.dayText(plan.checkOn)),
            "steps": .array(plan.steps.map { step in
                ["title": .string(step.title), "area": .string(step.area.rawValue), "decision": .string(step.decision.rawValue)]
            }),
        ]
    }
}
