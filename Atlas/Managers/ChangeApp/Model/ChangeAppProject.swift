//
//  ChangeAppProject.swift
//  Atlas
//

import Foundation

/// The Xcode project Change the App… works in (board 100): its folder, the
/// `.xcodeproj` found there and whether it builds the app's bundle ID, so
/// “Link Alba's Xcode Project” can show what it found before the person
/// uses it.
struct ChangeAppProject: Hashable, Sendable {
    var folder: String
    /// “Alba.xcodeproj”; nil when the folder has none Atlas can read.
    var projectName: String?
    /// The `.xcodeproj`'s whole path, for Open in Xcode.
    var projectPath: String?
    /// The folder's projects set the app's bundle ID.
    var matchesBundleID: Bool

    /// “~/Developer/Alba · Alba.xcodeproj”.
    var displayPath: String {
        let folder = ProjectFolderPath.abbreviated(folder)
        guard let projectName else { return folder }
        return "\(folder) · \(projectName)"
    }

    /// What `folder` holds, read now (the folder must be readable).
    static func read(folder: String, bundleID: String) -> ChangeAppProject {
        let url = URL(filePath: folder, directoryHint: .isDirectory)
        let project = ProjectFolderCheck.projects(in: url, depth: 2).first
        let check = ProjectFolderCheck.check(folder: folder)
        return ChangeAppProject(
            folder: folder, projectName: project?.lastPathComponent, projectPath: project?.path(percentEncoded: false),
            matchesBundleID: check.bundleIDs.contains(bundleID)
        )
    }

    /// The branch the folder's repository is on, from `.git/HEAD` (“ref:
    /// refs/heads/main”); nil when it isn't a repository or is detached.
    static func currentBranch(in folder: URL) -> String? {
        guard let head = try? String(contentsOf: folder.appending(path: ".git/HEAD"), encoding: .utf8) else { return nil }
        return branch(fromHead: head)
    }

    static func branch(fromHead head: String) -> String? {
        let prefix = "ref: refs/heads/"
        let line = head.trimmingCharacters(in: .whitespacesAndNewlines)
        guard line.hasPrefix(prefix) else { return nil }
        let name = String(line.dropFirst(prefix.count))
        return name.isEmpty ? nil : name
    }
}
