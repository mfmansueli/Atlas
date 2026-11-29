//
//  ChangeAppReport.swift
//  Atlas
//

import Foundation

/// What Claude Code reported with `report_app_change` at the end of a
/// Change the App… run (board 100): the files it changed with their lines
/// added and removed, whether the app built and its tests passed, the
/// commit on the branch, or, when the build failed, where and why. Atlas
/// writes every line the sheet shows from these facts; only `summary` and
/// the problem's message are the assistant's words, checked before they're
/// kept (`ChangeAppReportCheck`).
struct ChangeAppReport: Codable, Hashable, Sendable {
    enum Status: String, Codable, Hashable, Sendable {
        case changed
        case failed
    }

    struct Problem: Codable, Hashable, Sendable {
        /// “OnboardingView.swift”.
        var file: String?
        var line: Int?
        /// “PremiumOfferPage” isn't in the Alba target.
        var message: String
    }

    struct File: Codable, Hashable, Sendable {
        var path: String
        var added: Int
        var removed: Int
        var isNew = false
        /// A strings catalog's languages: “23 languages”.
        var languages: Int?
    }

    var status: Status
    /// “Onboarding now ends on a Premium page with the free week.”
    var summary: String?
    var files: [File] = []
    var built: Bool?
    var testsPassed: Int?
    var testsFailed: Int?
    /// The short commit on the branch, “3f9c2e1”.
    var commit: String?
    /// Commits on the branch.
    var commits: Int?
    var problem: Problem?
    var reportedAt: Date

    /// The diff's rows: “New” or “23 languages” beside a file.
    var diffFiles: [DiffFile] {
        files.map { file in
            let pill: String? = if let languages = file.languages {
                String(localized: "\(languages) languages", comment: "kind:pill · a strings file a change touched")
            } else if file.isNew {
                String(localized: "New", comment: "kind:pill · a file a change added")
            } else {
                nil
            }
            return DiffFile(path: file.path, added: file.added, removed: file.removed, pill: pill)
        }
    }

    /// “OnboardingView.swift, line 88”.
    var problemPlace: String? {
        guard let file = problem?.file else { return nil }
        guard let line = problem?.line else { return file }
        return String(localized: "\(file), line \(line)", comment: "kind:error · where a build failed")
    }
}
