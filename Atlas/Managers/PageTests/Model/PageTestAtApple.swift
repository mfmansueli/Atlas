//
//  PageTestAtApple.swift
//  Atlas
//

import Foundation

/// The app's page test in App Store Connect, made by Atlas or anywhere
/// else, with its versions.
struct PageTestAtApple: Codable, Hashable, Sendable {
    var experiment: ProductPageExperiment
    var versions: [PageTestVersionAtApple] = []

    /// Its name, or what it is when it has none.
    var name: String {
        let name = experiment.name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return name.isEmpty ? String(localized: "Page test", comment: "kind:title · a page test without a name") : name
    }

    /// The version put on the page, if one was.
    var usedVersion: PageTestVersionAtApple? { versions.first { $0.treatment.promotedDate != nil } }

    func version(id: String) -> PageTestVersionAtApple? { versions.first { $0.id == id } }

    /// Its name at Apple, else its letter in the test.
    func title(of version: PageTestVersionAtApple) -> String {
        let name = version.treatment.name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return name.isEmpty ? PageTestDraft.title(at: versions.firstIndex { $0.id == version.id } ?? 0) : name
    }

    /// Shares add up with this many versions, none counted as one.
    var share: PageTestShare { PageTestShare(traffic: experiment.trafficProportion ?? 0, versions: versions.count) }

    /// Running since `startDate`, and not over.
    var isRunning: Bool { experiment.state == "APPROVED" }
    /// App Review said yes and it waits to be started.
    var isApproved: Bool { experiment.state == "ACCEPTED" }
    /// With App Review now.
    var isInReview: Bool { ["WAITING_FOR_REVIEW", "IN_REVIEW"].contains(experiment.state ?? "") }
}
