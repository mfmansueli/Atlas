//
//  ChangeAppProgress.swift
//  Atlas
//

import Foundation

/// How far a Change the App… run has come, in its four countable steps
/// (board 100): read the code, change it, build, run the tests. Each is
/// reached by the run's own tool calls (a file read or search, an Edit or
/// Write, xcodebuild build, xcodebuild test), never by time, and never
/// goes back.
struct ChangeAppProgress: Equatable, Sendable {
    enum Step: Int, CaseIterable, Sendable {
        case read
        case change
        case build
        case test

        var title: String {
            switch self {
            case .read: String(localized: "Read the code", comment: "kind:progress-step · Change the App…")
            case .change: String(localized: "Change the code", comment: "kind:progress-step · Change the App…")
            case .build: String(localized: "Build the app", comment: "kind:progress-step · Change the App…")
            case .test: String(localized: "Run the tests", comment: "kind:progress-step · Change the App…")
            }
        }

        /// The short word for the failed sheet's Steps row.
        var word: String {
            switch self {
            case .read: String(localized: "Read", comment: "kind:label · a Change the App… step")
            case .change: String(localized: "Change", comment: "kind:label · a Change the App… step")
            case .build: String(localized: "Build", comment: "kind:label · a Change the App… step")
            case .test: String(localized: "Tests", comment: "kind:label · a Change the App… step")
            }
        }
    }

    var current: Step = .read
    /// Distinct files read so far, for “Read the code · 3 files”.
    var filesRead = 0
    /// The file being changed: “OnboardingView.swift”.
    var changing: String?

    static func make(activity: [ClaudeCodeActivity]) -> ChangeAppProgress {
        var progress = ChangeAppProgress()
        var read: Set<String> = []
        for line in activity {
            guard let step = step(for: line) else { continue }
            if line.kind == .file, step == .read { read.insert(line.text) }
            if step == .change { progress.changing = changedFile(line.text) }
            if step.rawValue > progress.current.rawValue { progress.current = step }
        }
        progress.filesRead = read.count
        return progress
    }

    /// The step a line of the run's activity belongs to; nil for the rest.
    static func step(for line: ClaudeCodeActivity) -> Step? {
        switch line.kind {
        case .file: return line.text.hasPrefix("Edit ") || line.text.hasPrefix("Write ") ? .change : .read
        case .search: return .read
        case .command:
            guard line.text.hasPrefix("xcodebuild") else { return nil }
            let words = Set(line.text.split(separator: " ").map(String.init))
            if words.contains("test") || words.contains("test-without-building") { return .test }
            return words.contains("build") || words.contains("build-for-testing") ? .build : nil
        default: return nil
        }
    }

    private static func changedFile(_ text: String) -> String? {
        let name = text.split(separator: " ", maxSplits: 1).dropFirst().first.map(String.init)
        return name?.isEmpty == false ? name : nil
    }

    var progress: AIProgress {
        AIProgress(done: current.rawValue + 1, total: Step.allCases.count)
    }

    /// The headline: “Changing OnboardingView.swift”.
    var headline: String {
        switch current {
        case .read: String(localized: "Reading the code", comment: "kind:progress-step · Change the App…")
        case .change:
            changing.map { String(localized: "Changing \($0)", comment: "kind:progress-step · Change the App…") }
                ?? String(localized: "Changing the code", comment: "kind:progress-step · Change the App…")
        case .build: String(localized: "Building the app", comment: "kind:progress-step · Change the App…")
        case .test: String(localized: "Running the tests", comment: "kind:progress-step · Change the App…")
        }
    }

    var units: [LoopRunUnit] {
        Step.allCases.map { step in
            let state: LoopRunUnit.State = step.rawValue < current.rawValue ? .done : step == current ? .now : .later
            var title = step.title
            if step == .read, filesRead > 0, current != .read {
                title = String(localized: "\(step.title) · \(filesRead) files", comment: "kind:progress-step · Change the App…")
            }
            return LoopRunUnit(id: step.rawValue, title: title, state: state)
        }
    }

    /// VoiceOver: “Changing the app, step 2 of 4”.
    var accessibilityLabel: String {
        String(
            localized: "Changing the app, step \(current.rawValue + 1) of \(Step.allCases.count)",
            comment: "kind:accessibility-label · Change the App… while it runs"
        )
    }
}
