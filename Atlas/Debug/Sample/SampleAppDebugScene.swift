//
//  SampleAppDebugScene.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// One of `SampleAppDebugScenes`: opens the sample, then does what a
/// person would to reach the state.
struct SampleAppDebugScene: View {
    let id: String

    @Environment(SampleSession.self) private var sample
    @Environment(ProGate.self) private var pro: ProGate?
    @Environment(\.openSettings) private var openSettings
    @State private var isReady = false

    var body: some View {
        MainWindowContent()
            .task {
                guard !isReady else { return }
                isReady = true
                await start()
            }
    }

    private func start() async {
        guard id != "sm-welcome" else { return }
        sample.open()
        guard let workspace = sample.workspace else { return }
        prepare(workspace)
        await DebugWindowReady.wait()
        // The window makes its content once the workspace shows.
        var tries = 0
        while workspace.window.content == nil, tries < 100 {
            tries += 1
            try? await Task.sleep(for: .milliseconds(100))
        }
        guard let navigator = workspace.window.content?.navigator else { return }
        if let section = AppWorkspaceSection.allCases.first(where: { id == "sm-page-\($0.rawValue)" }) {
            navigator.open(section, appID: workspace.app.id)
        }
        switch id {
        case "sm-connect": sample.connectAccount()
        case "sm-over": sample.startOver()
        // As the page's own button: the section stops it.
        case "sm-need": navigator.open(.screenshots, intent: .autopilot(.makeScreenshots), appID: workspace.app.id)
        case "sm-need-code": _ = SampleGuide.stops(SampleNeed.code)
        case "sm-submit": navigator.openSubmit(.list)
        case "sm-rp", "sm-pushing", "sm-after", "sm-pushed", "sm-act": await push(id, workspace: workspace, navigator: navigator)
        case "sm-stg", "sm-stg-pro", "sm-stg-ai", "sm-pw": settings()
        case "sm-pp-wait", "sm-pp-approved", "sm-pp-rejected": await page(workspace: workspace, navigator: navigator)
        default: break
        }
    }

    private func settings() {
        SettingsNavigation.shared.pane = switch id {
        case "sm-stg": .accounts
        case "sm-stg-ai": .assistants
        default: .pro
        }
        openSettings()
        if id == "sm-pw" { pro?.showPlansInSettings() }
    }

    /// The page 1.4 has with App Review, and the answer to it.
    private func page(workspace: SampleWorkspace, navigator: WorkspaceNavigator) async {
        navigator.open(.productPages, appID: workspace.app.id)
        try? await Task.sleep(for: .seconds(3))
        guard let model = workspace.window.content?.sectionModels.models(for: workspace.app.id).productPages,
              let page = model.pages.first(where: { $0.editing?.state == .inReview || $0.editing?.state == .waitingForReview })
        else { return }
        model.selectedPageID = page.id
        guard id != "sm-pp-wait" else { return }
        await model.showSampleAnswer(id == "sm-pp-approved" ? .approval : .rejection, to: page)
    }

    /// Where the version is when the window opens.
    private func prepare(_ workspace: SampleWorkspace) {
        let state = workspace.releaseState
        switch id {
        case "sm-wait":
            state.phase = .waiting
            // The answer is to a review, which Submit would have made.
            if let sent = SampleReleaseData.status(.waiting).submission { state.review?.submissions.append(sent) }
        case "sm-rejected":
            state.phase = .rejected
            RejectionStore.shared.set(SampleRejection.report(version: SampleReleaseData.versionString))
        case "sm-approved": state.phase = .pending
        default: break
        }
    }

    private func push(_ id: String, workspace: SampleWorkspace, navigator: WorkspaceNavigator) async {
        workspace.changes.upsert(contentsOf: SamplePushHistory.records.first?.restoringChanges().prefix(5).map(\.self) ?? [])
        if id != "sm-act" { navigator.openReview(on: .toPush) }
        guard id != "sm-rp" else { return }
        workspace.push.push(workspace.changes.changes)
        guard id == "sm-act" else { return }
        while workspace.push.isRunning {
            try? await Task.sleep(for: .milliseconds(100))
        }
        workspace.push.dismissFinished()
        navigator.openReview(on: .activity)
    }
}
#endif
