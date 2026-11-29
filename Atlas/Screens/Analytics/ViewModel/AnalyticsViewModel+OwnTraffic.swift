//
//  AnalyticsViewModel+OwnTraffic.swift
//  Atlas
//

import Foundation

/// "Is this you?" (board 96) and the two paths' state (board 95).
/// Leaving a territory out is level 1: a toast with Undo, nothing sent,
/// every Atlas total worked out again without it. Apple's reports keep it.
extension AnalyticsViewModel {
    /// What the person answered for this app.
    var traffic: TrafficChoices { store.traffic(for: app.id) }

    /// The top of the Overview: skeleton, too few, or the two paths.
    var twoPathState: TwoPathState? {
        TwoPathState.make(report: twoPath, isLoading: activity.isLoading)
    }

    /// "Italy", "Italy and Spain".
    var leftOutNames: String { dataset.leftOutNames }

    /// The period line's end (board 95–96): "Italy left out · Nov 25–27
    /// still arriving".
    var periodStatusText: String? {
        let parts = [
            dataset.hasLeftOut ? OwnTrafficSuspect.leftOutLine(leftOutNames) : nil,
            twoPath?.arrivingText,
        ].compactMap(\.self)
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    /// The territory to ask about now, if any.
    func ownTrafficSuspect() -> OwnTrafficSuspect? {
        guard setup == .ready, let period = funnel?.period else { return nil }
        return OwnTrafficDetector.suspect(dataset, period: period, region: macRegion, ratings: territoryRatings, skip: traffic.answered)
    }

    // MARK: - Answers

    /// "Leave Italy Out": the choice is kept at once; the totals follow on
    /// the next turn, with "Recalculating without Italy…" until then.
    func leaveOut(_ code: String) {
        store.updateTraffic({ $0.leaveOut(code) }, for: app.id)
        let name = AnalyticsDataset.territoryName(code)
        showToast(OwnTrafficSuspect.leftOutToast(name)) { [weak self] in self?.includeAgain(code) }
        startRecalculating(code)
    }

    /// "It's Real Traffic": the card goes and Atlas never asks about it
    /// again; Undo lets it ask again.
    func keepIn(_ code: String) {
        store.updateTraffic({ $0.keepIn(code) }, for: app.id)
        ownTraffic = ownTrafficSuspect()
        let name = AnalyticsDataset.territoryName(code)
        showToast(OwnTrafficSuspect.keptInToast(name)) { [weak self] in
            guard let self else { return }
            store.updateTraffic({ $0.forgetKeptIn(code) }, for: app.id)
            ownTraffic = ownTrafficSuspect()
        }
    }

    /// "Include Again", from the quiet line, Break It Down or Undo.
    func includeAgain(_ code: String) {
        store.updateTraffic({ $0.includeAgain(code) }, for: app.id)
        recalculation = .idle
        recompute()
    }

    /// The quiet line's Include Again: every left-out territory.
    func includeAllAgain() {
        for code in traffic.leftOut {
            store.updateTraffic({ $0.includeAgain(code) }, for: app.id)
        }
        recalculation = .idle
        recompute()
    }

    /// "Recalculating without Italy…" → Cancel: Italy stays in.
    func cancelLeavingOut() {
        guard case let .recalculating(code) = recalculation else { return }
        toast = nil
        toastUndo = nil
        includeAgain(code)
    }

    /// The failed recalculation's Try Again.
    func retryLeavingOut() {
        guard case let .failed(code, _) = recalculation else { return }
        startRecalculating(code)
    }

    // MARK: - Toast

    func undoToast() {
        let undo = toastUndo
        toast = nil
        toastUndo = nil
        undo?()
    }

    func dismissToast() {
        toast = nil
        toastUndo = nil
    }

    private func showToast(_ text: String, undo: @escaping () -> Void) {
        toast = ToastMessage(text: text, canUndo: true)
        toastUndo = undo
    }

    // MARK: - Recalculating

    private func startRecalculating(_ code: String) {
        recalculation = .recalculating(code)
        Task { @MainActor [weak self] in
            await Task.yield()
            self?.finishRecalculating(code)
        }
    }

    /// Works everything out without the territory, unless Cancel came
    /// first.
    func finishRecalculating(_ code: String) {
        guard case .recalculating(code) = recalculation else { return }
        recompute()
        guard let period = funnel?.period else {
            recalculation = .idle
            return
        }
        recalculation = LeftOutRecalculation.canSplit(dataset, period: period) ? .idle : .failed(code, period: period)
    }
}
