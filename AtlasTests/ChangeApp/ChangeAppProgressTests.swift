//
//  ChangeAppProgressTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Change the App…'s four countable steps (board 100), from the run's own
/// tool calls: reading, changing, building and testing, never from time
/// and never going back; and the sheet each state shows.
@Suite("Change the App · run progress")
struct ChangeAppProgressTests {
    private func line(_ kind: ClaudeCodeActivity.Kind, _ text: String, _ id: Int) -> ClaudeCodeActivity {
        ClaudeCodeActivity(id: id, date: .distantPast, kind: kind, text: text)
    }

    @Test func readingCountsTheFilesRead() {
        let progress = ChangeAppProgress.make(activity: [
            line(.file, "Read OnboardingView.swift", 1), line(.file, "Read OnboardingView.swift", 2), line(.file, "Read PremiumStore.swift", 3),
            line(.search, "Search for “Premium”", 4),
        ])
        #expect(progress.current == .read)
        #expect(progress.filesRead == 2)
        #expect(progress.progress.label == "1 of 4")
        #expect(progress.headline == "Reading the code")
    }

    @Test func anEditIsTheChangeStepAndNamesTheFile() {
        let progress = ChangeAppProgress.make(activity: [
            line(.file, "Read OnboardingView.swift", 1), line(.command, "git switch -c atlas/free-week", 2), line(.file, "Edit OnboardingView.swift", 3),
        ])
        #expect(progress.current == .change)
        #expect(progress.headline == "Changing OnboardingView.swift")
        #expect(progress.units.map(\.state) == [.done, .now, .later, .later])
        #expect(progress.units.first?.title == "Read the code · 1 files")
        #expect(progress.accessibilityLabel == "Changing the app, step 2 of 4")
    }

    @Test func xcodebuildIsBuildThenTest() {
        #expect(ChangeAppProgress.step(for: line(.command, "xcodebuild -scheme Lumen -destination generic/platform=iOS build", 1)) == .build)
        #expect(ChangeAppProgress.step(for: line(.command, "xcodebuild -scheme Lumen test", 1)) == .test)
        #expect(ChangeAppProgress.step(for: line(.command, "xcodebuild -list", 1)) == nil)
        #expect(ChangeAppProgress.step(for: line(.command, "git status", 1)) == nil)
        #expect(ChangeAppProgress.step(for: line(.atlas, "report_app_change", 1)) == nil)
    }

    @Test func progressNeverGoesBack() {
        let progress = ChangeAppProgress.make(activity: [
            line(.command, "xcodebuild -scheme Lumen test", 1), line(.file, "Read OnboardingView.swift", 2), line(.file, "Edit A.swift", 3),
        ])
        #expect(progress.current == .test)
    }

    @Test func theSheetFollowsTheChange() {
        let folder = LoopDebugData.folder
        #expect(ChangeAppSheetState.make(folder: nil, link: nil, run: nil) == .unlinked)
        #expect(ChangeAppSheetState.make(folder: folder, link: nil, run: nil) == .start)
        #expect(ChangeAppSheetState.make(folder: folder, link: LoopDebugData.link(.stopped), run: nil) == .start)
        #expect(ChangeAppSheetState.make(folder: folder, link: LoopDebugData.link(.running), run: nil) == .running(ChangeAppProgress()))
        #expect(ChangeAppSheetState.make(folder: folder, link: LoopDebugData.link(.changed), run: nil) == .changed)
        #expect(ChangeAppSheetState.make(folder: folder, link: LoopDebugData.link(.waitingForBuild), run: nil) == .changed)
        #expect(ChangeAppSheetState.make(folder: nil, link: LoopDebugData.link(.failed), run: nil) == .failed)
    }

    @Test func theFailedStepsLineSaysWhereItStopped() {
        #expect(ChangeAppSheetState.stepsLine(report: LoopDebugData.failed, reached: .build) == "Read done · Change done · Build failed · Tests not run")
        #expect(ChangeAppSheetState.stepsLine(report: nil, reached: .change) == "Read done · Change failed · Build not run · Tests not run")
    }

    @Test func theDiffRowsCarryTheirPills() {
        let files = LoopDebugData.changed.diffFiles
        #expect(files.map(\.pill) == [nil, "New", "23 languages"])
        #expect(LoopDebugData.failed.problemPlace == "OnboardingView.swift, line 88")
    }
}
#endif
