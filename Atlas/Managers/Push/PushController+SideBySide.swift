//
//  PushController+SideBySide.swift
//  Atlas
//

import Foundation
import OSLog

// A change's requests in order, except those that don't wait for each other
// (`PushRequestRun`), which go a few at once; and what a step reports of
// the countries or languages it goes to, for the change's row.
extension PushController {
    /// Sends what's left of the item's requests.
    func sendRequests(of index: Int, transport: any PushTransport) async throws {
        let requests = items[index].change.pushRequests
        let runs = PushRequestRun.runs(in: requests)
        while items[index].sentRequestCount < requests.count {
            let step = items[index].sentRequestCount
            if let run = runs.first(where: { $0.range.contains(step) }) {
                try await send(run, of: requests, at: index, transport: transport)
            } else {
                try await sendLogged(requests[step], at: index, transport: transport)
                update(index) { $0.noteSent(step) }
            }
        }
    }

    /// Sends the run's countries or languages a few at once. After one that
    /// fails no other starts, and a retry sends only what's missing.
    private func send(_ run: PushRequestRun, of requests: [PushRequest], at index: Int, transport: any PushTransport) async throws {
        let step = run.range.lowerBound
        let item = items[index]
        let left = run.lanes.filter { !$0.steps.allSatisfy(item.hasSent) }
        let report: (PushStepPartsEvent) -> Void = { [self] event in
            if run.namesParts { noteParts(event, of: run.kind, step: step, at: index) }
        }
        let missing = Set(left.map(\.partID))
        report(.listed(run.lanes.map(\.partID), done: Set(run.lanes.map(\.partID)).subtracting(missing)))
        defer { update(index) { $0.progressNote = nil } }
        try await slots.forEach(left, key: run.slotKey) { @MainActor [self] lane in
            for step in lane.steps where !items[index].hasSent(step) {
                try await sendLogged(requests[step], at: index, transport: transport)
                update(index) { $0.noteSent(step) }
            }
        } finished: { lane, _ in
            report(.changed([lane.partID], .done))
        } starting: { lane in
            report(.changed([lane.partID], .sending))
        } failed: { lane, error in
            report(.changed([lane.partID], PushProgressState(partError: error)))
        }
    }

    /// Sends one of the item's requests; a failure goes to the log too.
    private func sendLogged(_ request: PushRequest, at index: Int, transport: any PushTransport) async throws {
        do {
            try await send(request, at: index, transport: transport)
        } catch {
            let id = items[index].id
            // Method and path only: bodies can hold texts and secrets.
            Self.logger.error("\(id, privacy: .public): \(request.method.rawValue, privacy: .public) \(request.path, privacy: .public) failed: \(String(describing: error), privacy: .public)")
            throw error
        }
    }

    /// Keeps where a step's countries or languages stand, and says how many
    /// went: "Prices · 40 of 175".
    func noteParts(_ event: PushStepPartsEvent, of kind: PushStepParts.Kind, step: Int, at index: Int) {
        update(index) { item in
            var parts = item.parts[step] ?? PushStepParts(kind)
            parts.apply(event)
            item.parts[step] = parts
            guard let title = item.outline.first(where: { $0.range.contains(step) })?.title else { return }
            item.progressNote = String(localized: "\(title) · \(parts.doneCount) of \(parts.count)", comment: "kind:progress-step")
        }
    }
}
