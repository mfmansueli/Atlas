//
//  GrowPlanDebugScripts.swift
//  Atlas
//

#if DEBUG
import Foundation

/// The pretend helper's runs for boards 99 and 100: a grow plan reading
/// Analytics, one that stops early, and Change the App… changing
/// OnboardingView.swift.
enum GrowPlanDebugScripts {
    private typealias Line = DebugUnixScriptRunner.Line
    private typealias Stream = ClaudeCodeDebugStream
    typealias Script = DebugUnixScriptRunner.Script

    /// At “Read Analytics”, 2 of 4; it never ends.
    static let working = Script(lines: [
        Line(delay: .milliseconds(200), text: Stream.started()),
        Line(delay: .milliseconds(200), text: Stream.atlas("get_overview", id: "g1")),
        Line(delay: .milliseconds(200), text: Stream.atlas("get_analytics_funnel", id: "g2")),
    ], exitStatus: nil)

    /// Lost Atlas after the overview: the plan never came.
    static let stopped = Script(lines: [
        Line(delay: .milliseconds(200), text: Stream.started()),
        Line(delay: .milliseconds(200), text: Stream.atlas("get_overview", id: "g1")),
        Line(delay: .milliseconds(200), text: Stream.result(isError: true, text: "MCP session closed after 41 s.")),
    ], exitStatus: 1)

    /// Read three files, now changing OnboardingView.swift: 2 of 4.
    static let changing = Script(lines: [
        Line(delay: .milliseconds(200), text: Stream.started()),
        Line(delay: .milliseconds(150), text: Stream.read(LoopDebugData.folder + "/Onboarding/OnboardingView.swift", id: "c1")),
        Line(delay: .milliseconds(150), text: Stream.read(LoopDebugData.folder + "/Onboarding/OnboardingStep.swift", id: "c2")),
        Line(delay: .milliseconds(150), text: Stream.read(LoopDebugData.folder + "/Store/PremiumStore.swift", id: "c3")),
        Line(delay: .milliseconds(150), text: Stream.command("git switch -c atlas/free-week", id: "c4")),
        Line(delay: .milliseconds(150), text: Stream.edit(LoopDebugData.folder + "/Onboarding/OnboardingView.swift", id: "c5")),
    ], exitStatus: nil)
}
#endif
