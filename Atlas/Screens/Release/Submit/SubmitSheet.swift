//
//  SubmitSheet.swift
//  Atlas
//

import SwiftUI

/// Submit for Review: everything that's ready for Apple in one list, sent
/// with one button (README-DS §21). The questions come before it; the
/// build, the release and what's inside a review open over it, in the same
/// sheet, and go back to it.
struct SubmitSheet: View {
    let release: ReleaseViewModel
    /// What comes next, once the sheet is gone.
    let onExit: (SubmitExit) -> Void

    @State private var model: SubmitSheetModel
    @State private var windowHeight = SheetParentHeightReader.currentWindowHeight()
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(ClaudeCodeLauncher.self) private var launcher

    init(viewModel release: ReleaseViewModel, intent: SubmitIntent, onExit: @escaping (SubmitExit) -> Void) {
        self.release = release
        self.onExit = onExit
        _model = State(initialValue: SubmitSheetModel(release: release, intent: intent))
    }

    var body: some View {
        page
            .frame(width: width)
            .environment(\.submitSheetMaxHeight, (windowHeight ?? Metrics.minimumWindowHeight) - Metrics.submitSheetWindowMargin)
            .background { SheetParentHeightReader(height: $windowHeight) }
            .modifier(ReleaseConfirmation(viewModel: release, isInSheet: true))
            .interactiveDismissDisabled(model.isBusy)
            .onExitCommand { if !model.isBusy { Task { await model.leave() } } }
            .onAppear { release.isSheetOpen = true }
            .onDisappear { release.isSheetOpen = false }
            .task {
                await model.start()
                #if DEBUG
                await ReleaseDebugLaunch.performPending(on: model)
                #endif
            }
            .task { await model.keepFresh() }
            .task { await release.linkClaims.refresh(release.app, launcher: launcher) }
            .onChange(of: model.exit) { _, exit in
                guard let exit else { return }
                onExit(exit)
                dismiss()
            }
            .onChange(of: model.opensMessage) { _, opens in
                guard opens else { return }
                model.opensMessage = false
                if !SampleGuide.stops(release.appStoreConnectURL) { openURL(release.appStoreConnectURL) }
            }
            .onChange(of: release.busyAction) { old, new in
                if old == .cancelSubmission, new == nil, release.actionError == nil { model.canceled() }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("submit.sheet")
    }

    @ViewBuilder
    private var page: some View {
        if model.isReading {
            SubmitLoadingPage(done: model.readSteps) { Task { await model.perform(.close) } }
        } else if let question = model.question {
            SubmitQuestionPage(model: model, question: question)
        } else {
            switch model.page {
            case .build: SubmitBuildPage(model: model)
            case .release: SubmitReleasePage(model: model)
            case .list, .inside, .takeOut, .question:
                if let content = model.content {
                    SubmitContentPage(
                        content: content, error: error, progress: release.submitProgress, isBusy: model.isBusy, firstRowID: model.firstRowID
                    ) { action in Task { await model.perform(action) } }
                        .id(model.page)
                }
            }
        }
    }

    /// Why Submit, Take It Out or Cancel Submission didn't go.
    private var error: AppleErrorCopy? {
        release.submitError ?? release.actionError.map { AppleErrorCopy(summary: $0, details: nil) }
    }

    private var width: CGFloat {
        if model.isReading { return Metrics.submitSheetWidth }
        return switch model.page {
        case .list, .inside: Metrics.submitSheetWidth
        case .question: Metrics.questionSheetWidth
        case .build, .release: Metrics.submitChoiceWidth
        case .takeOut: Metrics.submitTakeOutWidth
        }
    }
}
