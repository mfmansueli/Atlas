//
//  ChangeAppLink.swift
//  Atlas
//

import Foundation

/// One change Change the App… made, followed from what asked for it to the
/// release it ships in (board 100): the finding or plan step → the branch
/// and commit Claude Code made → the build uploaded after it → its
/// version. Next up and Results read it to say “Waiting for a build with
/// the fix” and “Build 45 includes the fix · Submit 1.2.3”.
struct ChangeAppLink: Identifiable, Codable, Hashable, Sendable {
    struct Build: Codable, Hashable, Sendable {
        /// “45”.
        var number: String
        var uploaded: Date?
        /// The version it was uploaded for, “1.2.3”.
        var version: String
    }

    var id: String
    var request: ChangeAppRequest
    /// `atlas/free-week-onboarding`.
    var branch: String
    /// The branch it started from, “main”, when Atlas could read it.
    var baseBranch: String?
    /// The project folder Claude Code worked in.
    var projectFolder: String
    var runID: UUID?
    var phase: ChangeAppPhase = .running
    var startedAt: Date
    /// When the change was done (reported, or its run ended).
    var finishedAt: Date?
    var report: ChangeAppReport?
    /// Why the run stopped when it reported nothing: its failure's title
    /// and technical words.
    var runProblem: String?
    var runProblemDetail: String?
    /// The build that includes the fix, once one arrived.
    var build: Build?

    var appID: StoreApp.ID { request.appID }

    /// “main”, when Atlas didn't read the base.
    var baseName: String { baseBranch ?? "main" }

    // MARK: - Next up's words (board 100)

    /// “Waiting for a build with the fix”, “Build 45 includes the fix”.
    var followTitle: String? {
        switch phase {
        case .waitingForBuild:
            String(localized: "Waiting for a build with the fix", comment: "kind:title · Next up, after Change the App…")
        case .buildReady:
            build.map { String(localized: "Build \($0.number) includes the fix", comment: "kind:title · Next up, after Change the App…") }
        default: nil
        }
    }

    /// The why under it.
    var followWhy: String? {
        switch phase {
        case .waitingForBuild:
            String(localized: "Upload from Xcode; Atlas checks App Store Connect every 5 minutes.", comment: "kind:why · Next up, after Change the App…")
        case .buildReady:
            String(localized: "Built from \(branch)\(commitSuffix).", comment: "kind:why · Next up, the build with the fix")
        default: nil
        }
    }

    /// “Submit 1.2.3 for Review…”, once the build is there.
    var submitTitle: String? {
        guard phase == .buildReady, let build else { return nil }
        return String(localized: "Submit \(build.version) for Review…", comment: "kind:button · Next up, the build with the fix")
    }

    /// “atlas/free-week · 3 files”.
    var branchLine: String {
        let files = report?.files.count ?? 0
        return files == 1
            ? String(localized: "\(branch) · 1 file", comment: "kind:hint · a change's branch and its files")
            : String(localized: "\(branch) · \(files) files", comment: "kind:hint · a change's branch and its files")
    }

    /// “ (3f9c2e1)”.
    private var commitSuffix: String {
        report?.commit.map { " (\($0))" } ?? ""
    }
}
