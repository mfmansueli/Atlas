//
//  ReviewsStore+AppleSummaries.swift
//  Atlas
//

import Foundation

// Apple's own summaries of the reviews. Apple doesn't say how often it
// writes them again, so they're read once a day, and only when someone
// opens Reviews or an assistant reads them.
extension ReviewsStore {
    static let summariesMaximumAge: TimeInterval = 24 * 60 * 60

    /// Reads them when they're old (or `force`). What fails leaves what's
    /// there, and is never an error: nobody asked for them.
    func refreshAppleSummaries(_ app: StoreApp, services: any ReviewsServices, force: Bool = false) async {
        guard force || needsAppleSummaries(app.id) else { return }
        summariesAskedAt[app.id] = now()
        guard let summaries = try? await services.appleSummaries(for: app) else { return }
        update(app.id) { archive in
            let known = Dictionary((archive.appleSummaries ?? []).map { ($0.id, $0) }) { first, _ in first }
            archive.appleSummaries = summaries.map { summary in
                var kept = summary
                // The same words need no second translation.
                if let before = known[summary.id], before.text == summary.text { kept.translation = before.translation }
                return kept
            }
            archive.appleSummariesReadAt = now()
        }
    }

    func keep(summaryTranslations: [AppleReviewSummary.ID: String], for appID: StoreApp.ID) {
        guard !summaryTranslations.isEmpty else { return }
        update(appID) { archive in
            for index in (archive.appleSummaries ?? []).indices {
                guard let id = archive.appleSummaries?[index].id, let text = summaryTranslations[id] else { continue }
                archive.appleSummaries?[index].translation = text
            }
        }
    }

    private func needsAppleSummaries(_ appID: StoreApp.ID) -> Bool {
        if let read = archive(for: appID).appleSummariesReadAt, now().timeIntervalSince(read) <= Self.summariesMaximumAge { return false }
        return summariesAskedAt[appID].map { now().timeIntervalSince($0) > Self.maximumAge } ?? true
    }
}
