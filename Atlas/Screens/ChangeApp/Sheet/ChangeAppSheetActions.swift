//
//  ChangeAppSheetActions.swift
//  Atlas
//

import Foundation

/// What Change the App…'s buttons do, given by the sheet (and by DEBUG
/// scenes, which only record them).
@MainActor
struct ChangeAppSheetActions {
    /// Start on a Branch.
    var start: () -> Void = {}
    /// Use This Project: links the folder Atlas found.
    var useProject: () -> Void = {}
    /// Choose Another Folder….
    var chooseFolder: () -> Void = {}
    /// Stop the run.
    var stop: () -> Void = {}
    /// Show Diff, Show Log: the run's output.
    var showOutput: () -> Void = {}
    /// Open in Xcode.
    var openInXcode: () -> Void = {}
    /// Try Again, on the same branch.
    var retry: () -> Void = {}
    /// Cancel, Close.
    var close: () -> Void = {}
}
