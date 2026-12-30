//
//  GrowPlanStore.swift
//  Atlas
//

import Foundation
import Observation

/// Each app's grow plan (board 99): the one `propose_plan` sent last, and
/// what the person decided about each step. Accepting a step puts it in
/// Next up (`acceptedSteps(appID:)`); nothing here reaches Apple. JSON in
/// Application Support when given a directory; in memory otherwise
/// (tests, DEBUG scenes).
@MainActor
@Observable
final class GrowPlanStore: AppKeyedStore {
    static let shared = GrowPlanStore(directory: sharedDirectory)

    static var defaultDirectory: URL {
        URL.applicationSupportDirectory.appending(path: "Atlas/GrowPlans")
    }

    private static var sharedDirectory: URL? {
        #if DEBUG
        if UnitTestHost.isRunning || DebugScene.requestedID != nil { return nil }
        #endif
        return defaultDirectory
    }

    private(set) var plans: [StoreApp.ID: GrowPlan] = [:]
    /// Goes up with every change, for lists that follow the plans (Next up).
    private(set) var revision = 0
    @ObservationIgnored private let directory: URL?
    @ObservationIgnored var now: () -> Date = { .now }

    init(directory: URL? = nil) {
        self.directory = directory
        guard let directory, let data = try? Data(contentsOf: Self.file(in: directory)) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        plans = (try? decoder.decode([StoreApp.ID: GrowPlan].self, from: data)) ?? [:]
    }

    // MARK: - Reading

    func plan(for appID: StoreApp.ID) -> GrowPlan? {
        plans[appID]
    }

    /// The steps the person accepted (and the ones done), in the plan's
    /// order: Next up lists them. Empty without a plan or once it's
    /// dismissed.
    func acceptedSteps(appID: StoreApp.ID) -> [GrowPlanStep] {
        guard let plan = plans[appID], !plan.isDismissed else { return [] }
        return plan.acceptedSteps
    }

    func step(_ id: GrowPlanStep.ID, appID: StoreApp.ID) -> GrowPlanStep? {
        plans[appID]?.steps.first { $0.id == id }
    }

    // MARK: - Writing

    /// A new plan from the assistant: it takes the old one's place.
    func set(_ plan: GrowPlan) {
        plans[plan.appID] = plan
        changed()
    }

    func accept(_ stepID: GrowPlanStep.ID, appID: StoreApp.ID) {
        decide(stepID, appID: appID, as: .accepted) { $0 == .suggested }
    }

    /// Accept Plan: every step still suggested.
    func acceptAll(appID: StoreApp.ID) {
        guard var plan = plans[appID] else { return }
        let date = now()
        for index in plan.steps.indices where plan.steps[index].decision == .suggested {
            plan.steps[index].decision = .accepted
            plan.steps[index].decidedAt = date
        }
        plans[appID] = plan
        changed()
    }

    func dismiss(_ stepID: GrowPlanStep.ID, appID: StoreApp.ID) {
        decide(stepID, appID: appID, as: .dismissed) { $0 == .suggested || $0 == .accepted }
    }

    /// Undo: an accepted or dismissed step is suggested again.
    func undo(_ stepID: GrowPlanStep.ID, appID: StoreApp.ID) {
        decide(stepID, appID: appID, as: .suggested) { $0 == .accepted || $0 == .dismissed }
    }

    /// What the step asked for happened (Next up or Results says so).
    func markDone(_ stepID: GrowPlanStep.ID, appID: StoreApp.ID) {
        decide(stepID, appID: appID, as: .done) { $0 != .dismissed }
    }

    /// Dismiss Plan: the steps still suggested are dismissed and the card
    /// goes until the next plan; accepted steps stay in Next up.
    func dismissPlan(appID: StoreApp.ID) {
        guard var plan = plans[appID] else { return }
        let date = now()
        for index in plan.steps.indices where plan.steps[index].decision == .suggested {
            plan.steps[index].decision = .dismissed
            plan.steps[index].decidedAt = date
        }
        plan.isDismissed = plan.acceptedSteps.isEmpty
        plans[appID] = plan
        changed()
    }

    private func decide(
        _ stepID: GrowPlanStep.ID, appID: StoreApp.ID, as decision: GrowPlanDecision, when allowed: (GrowPlanDecision) -> Bool
    ) {
        guard var plan = plans[appID], let index = plan.steps.firstIndex(where: { $0.id == stepID }),
              allowed(plan.steps[index].decision) else { return }
        plan.steps[index].decision = decision
        plan.steps[index].decidedAt = decision == .suggested ? nil : now()
        plans[appID] = plan
        changed()
    }

    // MARK: - File

    private func changed() {
        revision += 1
        guard let directory else { return }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try? encoder.encode(plans).write(to: Self.file(in: directory), options: .atomic)
    }

    private static func file(in directory: URL) -> URL {
        directory.appending(path: "plans.json")
    }

    // MARK: - Start Over in the Sample App

    func takeOut(_ appID: StoreApp.ID) -> @MainActor () -> Void {
        let kept = plans[appID]
        put(nil, for: appID)
        return { self.put(kept, for: appID) }
    }

    private func put(_ plan: GrowPlan?, for appID: StoreApp.ID) {
        guard plans[appID] != plan else { return }
        plans[appID] = plan
        changed()
    }
}
