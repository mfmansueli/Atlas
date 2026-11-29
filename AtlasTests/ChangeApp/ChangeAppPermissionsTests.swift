//
//  ChangeAppPermissionsTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Change the App…'s run (board 100) may change code only on its own
/// `atlas/` branch: it edits, builds, tests and commits there, and may
/// never push, merge, leave the branch, archive or upload.
@Suite("Change the App · permissions")
struct ChangeAppPermissionsTests {
    private let permissions = ClaudeCodeRunPurpose.changeApp(linkID: "change-1").permissions

    @Test func itsRunsUseTheBranchMode() {
        #expect(permissions == .changeApp)
        #expect(ClaudeCodeRunPurpose.growPlan.permissions == .readProject)
    }

    @Test func itMayEditAndCommitOnAnAtlasBranch() {
        let allowed = permissions.allowRules(port: 47321)
        #expect(allowed.contains("Edit"))
        #expect(allowed.contains("Write"))
        #expect(allowed.contains("Bash(git switch -c atlas/*)"))
        #expect(allowed.contains("Bash(git commit:*)"))
        #expect(!allowed.contains { $0.contains("git push") })
    }

    @Test func itMayNeverLeaveTheBranchOrShipIt() {
        let denied = permissions.denyRules
        for rule in ["Bash(git push:*)", "Bash(git merge:*)", "Bash(git rebase:*)", "Bash(git reset:*)", "Bash(git switch main*)",
                     "Bash(git checkout main*)", "Bash(git branch -D*)", "Bash(xcodebuild archive*)"]
        {
            #expect(denied.contains(rule), "\(rule)")
        }
    }

    @Test func itsPromptNamesTheRules() {
        #expect(permissions.systemPrompt.contains("never merge, rebase, reset, stash, amend or push"))
    }

    @Test func theBranchIsNamedFromTheChange() {
        #expect(ChangeAppTitle.branch(for: "Show the free week in onboarding") == "atlas/free-week-onboarding")
        #expect(ChangeAppTitle.branch(for: "Fix the crash on iPad", taken: ["atlas/crash-ipad"]) == "atlas/crash-ipad-2")
        #expect(ChangeAppTitle.branch(for: "Show!") == "atlas/change")
        #expect(ChangeAppTitle.titleCased("Show the free week in onboarding") == "Show the Free Week in Onboarding")
        #expect(ChangeAppTitle.titleCased("use iCloud in the OnboardingView") == "Use iCloud in the OnboardingView")
    }

    @Test func theBaseBranchIsReadFromHead() {
        #expect(ChangeAppProject.branch(fromHead: "ref: refs/heads/main\n") == "main")
        #expect(ChangeAppProject.branch(fromHead: "3f9c2e1d") == nil)
    }
}
#endif
