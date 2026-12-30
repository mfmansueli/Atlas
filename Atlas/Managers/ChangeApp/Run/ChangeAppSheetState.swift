//
//  ChangeAppSheetState.swift
//  Atlas
//

import Foundation

/// Which Change the App… sheet shows (board 100), from the app's linked
/// folder, the change and its run: Link the project first; then Start on
/// a Branch; the run counted in its four steps; the diff once it's on the
/// branch (also while Atlas waits for its build); or the failure, amber.
enum ChangeAppSheetState: Equatable {
    case unlinked
    case start
    case running(ChangeAppProgress)
    case changed
    case failed

    static func make(folder: String?, link: ChangeAppLink?, run: ClaudeCodeRun?) -> ChangeAppSheetState {
        guard let link, link.phase != .stopped else { return folder == nil ? .unlinked : .start }
        switch link.phase {
        case .running: return .running(ChangeAppProgress.make(activity: run?.activity ?? []))
        case .changed, .waitingForBuild, .buildReady: return .changed
        case .failed, .stopped: return .failed
        }
    }

    /// The failed sheet's Steps row: “Read done · Change done · Build failed ·
    /// Tests not run”, from the report, else from how far the run came.
    static func stepsLine(report: ChangeAppReport?, reached: ChangeAppProgress.Step) -> String {
        let failedStep: ChangeAppProgress.Step = if let report {
            if report.built == false { .build } else if (report.testsFailed ?? 0) > 0 { .test } else { reached }
        } else {
            reached
        }
        return ChangeAppProgress.Step.allCases.map { step in
            if step.rawValue < failedStep.rawValue {
                String(localized: "\(step.word) done", comment: "kind:label · a Change the App… step that worked")
            } else if step == failedStep {
                String(localized: "\(step.word) failed", comment: "kind:label · the Change the App… step that failed")
            } else {
                String(localized: "\(step.word) not run", comment: "kind:label · a Change the App… step that didn't run")
            }
        }
        .joined(separator: " · ")
    }
}
