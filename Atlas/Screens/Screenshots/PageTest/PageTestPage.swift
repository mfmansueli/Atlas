//
//  PageTestPage.swift
//  Atlas
//

import SwiftUI

/// The page test (README-DS §38, board 122), drawn in Screenshots' place:
/// the page now beside up to three versions, each with its share, its
/// pictures and what's new. Results are in App Store Connect only, so the
/// page never names a winner.
struct PageTestPage: View {
    @Bindable var model: PageTestModel
    let onBack: () -> Void

    /// Nil in previews and scenes without the main window.
    @Environment(WorkspaceNavigator.self) private var navigator: WorkspaceNavigator?
    @State private var isCompact = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.large) {
                PageTestHeader(model: model, onBack: onBack)
                if model.snapshot != nil {
                    notices
                    content
                } else if let error = model.loadError {
                    loadFailed(error)
                } else {
                    PageTestSkeleton(isCompact: isCompact)
                }
            }
            .padding(.horizontal, Spacing.xLarge)
            .padding(.vertical, Spacing.medium)
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
        .leavesChatRoom()
        .onGeometryChange(for: Bool.self) { $0.size.width < Metrics.pageTestCompactWidth } action: { isCompact = $0 }
        .overlay(alignment: .bottom) { toast }
        .animation(.default, value: model.toast)
        .task { await model.load() }
        .onChange(of: navigator?.refreshCount) { Task { await model.load() } }
        .sheet(item: $model.sheet, onDismiss: sheetClosed) { PageTestSheetView(model: model, sheet: $0) }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("pageTest.page")
    }

    @ViewBuilder
    private var content: some View {
        switch model.stage {
        case .preparing: PageTestSetupContent(model: model, isCompact: isCompact)
        case let .waiting(test): PageTestWaitingContent(model: model, test: test, isCompact: isCompact)
        case let .running(test): PageTestRunningContent(model: model, test: test, isCompact: isCompact)
        case let .used(test, version): PageTestUsedContent(model: model, test: test, version: version, isCompact: isCompact)
        }
    }

    @ViewBuilder
    private var notices: some View {
        if let failure = model.failure {
            notice(failure, button: String(localized: "Dismiss", comment: "kind:button"), identifier: "pageTest.failure") { model.failure = nil }
        } else if let error = model.loadError {
            notice(error, button: String(localized: "Try Again", comment: "kind:button"), identifier: "pageTest.stale") {
                Task { await model.load() }
            }
        }
        if let suggestion = model.suggestion {
            PageTestSuggestionCard(suggestion: suggestion) { model.takeSuggestion() } onDismiss: { model.dismissSuggestion() }
        }
    }

    private func notice(_ copy: AppleErrorCopy, button: String, identifier: String, action: @escaping () -> Void) -> some View {
        WrappingRow {
            ErrorCopyMessage(copy: copy)
                .growsInRow(minWidth: Metrics.pageTestTextMinWidth)
            Button(button, action: action)
                .buttonStyle(.bordered)
                .accessibilityIdentifier("\(identifier).button")
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(identifier)
    }

    private func loadFailed(_ error: AppleErrorCopy) -> some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            ErrorCopyMessage(copy: error)
            Button(String(localized: "Try Again", comment: "kind:button")) { Task { await model.load() } }
                .secondaryButton()
                .disabled(model.isLoading)
                .accessibilityIdentifier("pageTest.loadError.tryAgain")
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("pageTest.loadError")
    }

    @ViewBuilder
    private var toast: some View {
        if let toast = model.toast {
            ActionToast(message: toast, onUndo: { model.undo() }, onDismiss: {
                if model.toast == toast { model.toast = nil }
            })
            .padding(.bottom, Spacing.large)
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }

    /// A test App Review has to see goes with the one submission.
    private func sheetClosed() {
        guard let testID = model.submits else { return }
        model.submits = nil
        navigator?.openSubmit(.item(ReviewItem.id(.pageTest, testID)))
    }
}
