//
//  ClaudeCodePermissions+ChangeApp.swift
//  Atlas
//

import Foundation

/// Change the App… (board 100): the one run that commits code, scoped to a
/// branch of its own. It may create an `atlas/` branch, change files in the
/// project, build, test and commit there; it may never leave the branch,
/// merge, rebase, reset, delete branches or push, and never archives or
/// uploads a build: the person reviews the change and uploads from Xcode.
extension ClaudeCodePermissions {
    /// Branches Change the App… makes start with this.
    static let changeAppBranchPrefix = "atlas/"

    /// Making the branch, and committing on it.
    static let branchCommands = [
        "Bash(git switch -c \(changeAppBranchPrefix)*)",
        "Bash(git checkout -b \(changeAppBranchPrefix)*)",
        // Try Again goes on with the branch it made before.
        "Bash(git switch \(changeAppBranchPrefix)*)",
        "Bash(git checkout \(changeAppBranchPrefix)*)",
        "Bash(git add:*)",
        "Bash(git commit:*)",
    ]

    /// What would leave the branch or reach anyone else's copy.
    static let branchDenials = [
        "Bash(git push:*)",
        "Bash(git merge:*)",
        "Bash(git rebase:*)",
        "Bash(git reset:*)",
        "Bash(git cherry-pick:*)",
        "Bash(git branch -d*)",
        "Bash(git branch -D*)",
        "Bash(git branch -m*)",
        "Bash(git switch main*)",
        "Bash(git switch master*)",
        "Bash(git checkout main*)",
        "Bash(git checkout master*)",
        "Bash(git commit --amend*)",
        "Bash(git stash:*)",
    ]

    /// What Claude is told about the branch it works on.
    static let changeAppPrompt = """
    You may edit and write files in this project only, on a new branch. First run git status: when it shows uncommitted \
    changes, change nothing and report failed with that reason. Make the branch Atlas names with exactly git switch -c \
    <branch> (or git checkout -b <branch>); it starts with \(changeAppBranchPrefix). Never work on main or another \
    branch, never merge, rebase, reset, stash, amend or push, and never delete a branch. To check the change you may \
    run xcodebuild build and xcodebuild test for a simulator, xcrun simctl, xcrun xcresulttool, mkdir, ls, sleep and \
    echo, each on its own; never archive, export or upload a build: the person uploads it from Xcode. Keep the change \
    small and in the project's own style, add or update a test when the project has tests, then commit on the branch \
    with git add and git commit.
    """
}
