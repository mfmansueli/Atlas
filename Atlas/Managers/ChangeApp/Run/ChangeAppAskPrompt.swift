//
//  ChangeAppAskPrompt.swift
//  Atlas
//

import Foundation

/// What Change the App… asks Claude Code (board 100): the change, why, and
/// the branch to make it on, then build, test, commit there and report it
/// with `report_app_change`. Try Again names what failed before.
enum ChangeAppAskPrompt {
    static func text(for link: ChangeAppLink, retrying problem: String? = nil) -> String {
        let request = link.request
        let change = request.change.map { " \($0)" } ?? ""
        let start = String(localized: """
        Change \(request.appName)'s code (bundle ID \(request.bundleID)) in this project: \(request.title).\(change) Why: \
        \(request.why)
        """, comment: "kind:other · Change the App…'s prompt for Claude Code")
        let branch = problem == nil
            ? String(localized: """
            Work on a new branch: git switch -c \(link.branch), from \(link.baseName). Never change \(link.baseName) or any other branch.
            """, comment: "kind:other · Change the App…'s prompt for Claude Code")
            : String(localized: """
            The last try failed: \(problem ?? ""). Go on with the same branch: git switch \(link.branch), and fix it there.
            """, comment: "kind:other · Change the App…'s prompt for Claude Code")
        let steps = String(localized: """
        1. Read the code the change touches. 2. Change it, in the project's own style, with its strings in every language \
        the app has. 3. Build it for an iOS simulator with xcodebuild build. 4. Run the project's tests with xcodebuild \
        test when it has some. Then commit on the branch with git add and git commit.
        """, comment: "kind:other · Change the App…'s prompt for Claude Code")
        let report = String(localized: """
        Finish with report_app_change, linkId \(link.id): status changed, or failed when the build or tests fail; summary \
        (what the app does now, one sentence); files from git diff --numstat \(link.baseName)...HEAD (path, added, removed, \
        isNew, languages for a strings catalog); built; testsPassed and testsFailed; commit (short hash) and commits; and \
        for a failure, problem {file, line, message}. Never merge, push, archive or upload: the person reviews the \
        branch and uploads the build from Xcode.
        """, comment: "kind:other · Change the App…'s prompt for Claude Code")
        return [start, branch, steps, report].joined(separator: "\n\n")
    }
}
