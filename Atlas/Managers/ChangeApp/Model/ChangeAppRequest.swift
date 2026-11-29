//
//  ChangeAppRequest.swift
//  Atlas
//

import Foundation

/// What Change the App… asks Claude Code to change in the app's code
/// (board 100), from a finding with area app or a grow plan's step: the
/// change as a short title, why, what changes and what to expect, and
/// where it came from so the change can follow it into Results.
struct ChangeAppRequest: Codable, Hashable, Sendable {
    var appID: StoreApp.ID
    var appName: String
    var bundleID: String
    /// “Show the free week in onboarding”: the sheet's title, in title case.
    var title: String
    /// “0 of 24 downloads started a trial; onboarding never shows Premium.”
    var why: String
    /// What changes, in one sentence; nil leaves the title to say it.
    var change: String?
    /// “About 1 in 10 downloads start a trial”.
    var expected: String?
    var confidence: HowSure?
    /// The Analytics finding it fixes.
    var findingID: String?
    /// The grow plan step it does.
    var planStepID: String?

    /// From a finding whose fix is in the app's code: its change when the
    /// assistant named one, else its title.
    static func finding(_ finding: AnalyticsFinding, app: StoreApp) -> ChangeAppRequest {
        ChangeAppRequest(
            appID: app.id, appName: app.name, bundleID: app.bundleID, title: finding.codeChange ?? finding.title, why: finding.why,
            change: finding.details, confidence: finding.sureness, findingID: finding.id
        )
    }

    /// From a grow plan's step in the app's code.
    static func step(_ step: GrowPlanStep, app: StoreApp) -> ChangeAppRequest {
        ChangeAppRequest(
            appID: app.id, appName: app.name, bundleID: app.bundleID, title: step.title, why: step.why, change: step.change,
            expected: step.expected, confidence: step.confidence, planStepID: step.id
        )
    }

    /// “Show the Free Week in Onboarding”.
    var sheetTitle: String {
        ChangeAppTitle.titleCased(title)
    }
}
