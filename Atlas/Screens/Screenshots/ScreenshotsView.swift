//
//  ScreenshotsView.swift
//  Atlas
//

import SwiftUI

/// The Screenshots section: the banner, then the language page (one
/// language's screenshots with their suggested captions, or All
/// Languages), the App Store preview with Autopilot (Preview), or the bar
/// and the chosen view — the Sets matrix, the template editor, the captions
/// table or the captures, or what comes before them (no captures, no
/// template; on Apple Watch and Apple Vision Pro their own Captures page) —
/// plus the full-size viewer, the Locale Scope and Accept All
/// sheets and the captions' toast. The page test (board 122) takes the
/// place of all of it while it's open.
struct ScreenshotsView: View {
    @Bindable var viewModel: ScreenshotsViewModel
    /// Nil in previews and scenes without the main window.
    @Environment(WorkspaceNavigator.self) private var navigator: WorkspaceNavigator?
    @Environment(AppPreferences.self) private var preferences
    @Environment(ClaudeCodeLauncher.self) private var launcher: ClaudeCodeLauncher?
    @State private var sidebarToken = UUID()

    var body: some View {
        VStack(spacing: 0) {
            if let pageTest = viewModel.pageTest, viewModel.showsPageTest {
                PageTestPage(model: pageTest) { viewModel.showsPageTest = false }
            } else {
                screenshots
            }
        }
        .background(Palette.content)
        .overlay(alignment: .bottom) {
            if let toast = viewModel.captionToast {
                ActionToast(message: toast) {
                    Task { await viewModel.undoCaptionToast() }
                } onAction: {
                    viewModel.captionToast = nil
                    navigator?.review(section: .screenshots)
                } onDismiss: {
                    if viewModel.captionToast == toast { viewModel.captionToast = nil }
                }
                .padding(.bottom, Spacing.large)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.default, value: viewModel.captionToast)
        .sheet(isPresented: $viewModel.isAcceptAllCaptionsPresented) {
            AcceptAllSheet(
                selection: viewModel.acceptAllCaptionsSelection(),
                onCancel: { viewModel.isAcceptAllCaptionsPresented = false },
                onAccept: { ids, dontAsk in
                    if dontAsk { preferences.acceptsAllWithoutAsking = true }
                    Task { await viewModel.acceptCaptions(ids: ids, turnedOffAsking: dontAsk) }
                },
                captureImage: { viewModel.captureImage(for: $0) }
            )
        }
        .sheet(item: $viewModel.viewer) { target in
            ScreenshotViewerSheet(viewModel: viewModel, target: target)
        }
        .sheet(isPresented: isScopePresented) {
            LocaleScopeSheet(viewModel: viewModel)
        }
        .task {
            if !viewModel.isLoaded, !viewModel.isLoading { await viewModel.load() }
            #if DEBUG
            let debug = viewModel.services as? SampleScreenshotsServices
            let pushing = (viewModel.services as? DebugPushingScreenshotsServices)?.opening
            let sample = (viewModel.services as? SamplePushingScreenshotsServices)?.opening
            await (debug?.opening ?? pushing ?? sample)?.run(on: viewModel)
            #endif
        }
        .modifier(ScreenshotPushHooks(viewModel: viewModel))
        // Accepting a request to redo captures starts Claude Code from here,
        // before the Autopilot sheet ever opened.
        .onAppear { if let launcher { viewModel.studio.launcher = launcher } }
        .onChange(of: viewModel.tab, initial: true) {
            navigator?.hideSidebar(viewModel.tab.hidesSidebar && !viewModel.showsLanguagePage, for: sidebarToken)
        }
        .onChange(of: viewModel.showsLanguagePage) {
            navigator?.hideSidebar(viewModel.tab.hidesSidebar && !viewModel.showsLanguagePage, for: sidebarToken)
        }
        .onDisappear { navigator?.hideSidebar(false, for: sidebarToken) }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screenshots.root")
    }

    @ViewBuilder
    private var screenshots: some View {
        banners
        if viewModel.showsEmptyState {
            ScreenshotsEmptyView(viewModel: viewModel)
        } else if viewModel.showsLanguagePage, viewModel.isLoaded {
            ScreenshotsLanguagePage(viewModel: viewModel)
        } else if viewModel.showsDeviceCaptures {
            DeviceCapturesView(viewModel: viewModel)
        } else {
            if viewModel.tab != .preview {
                ScreenshotsBar(viewModel: viewModel)
                Divider()
            } else if viewModel.isLoaded {
                backBar
            }
            content
        }
    }

    @ViewBuilder
    private var content: some View {
        if !viewModel.isLoaded {
            if let message = viewModel.errorMessage {
                ContentUnavailableView {
                    Label("Couldn’t load the screenshots", systemImage: "exclamationmark.triangle")
                } description: {
                    Text(message)
                } actions: {
                    Button("Try Again") {
                        Task { await viewModel.load() }
                    }
                }
                .accessibilityIdentifier("screenshots.loadError")
            } else {
                ScreenshotsSkeleton()
            }
        } else {
            switch viewModel.tab {
            case .preview: ScreenshotStudioView(screenshots: viewModel)
            case .sets: prerequisites { SetsMatrixView(viewModel: viewModel) }
            case .template: prerequisites { TemplateEditorView(viewModel: viewModel) }
            case .captions: CaptionsView(viewModel: viewModel)
            case .captures: CapturesView(viewModel: viewModel)
            }
        }
    }

    /// Captures, then a template, before the matrix or the editor.
    @ViewBuilder
    private func prerequisites(@ViewBuilder _ content: () -> some View) -> some View {
        if !viewModel.hasCaptures {
            NoCapturesView(appName: viewModel.app.name, symbolName: viewModel.context.family.mainDisplay.symbolName) {
                viewModel.tab = .captures
                viewModel.captures.isImporterPresented = true
            } onUseLive: {
                viewModel.captures.useLiveScreenshots()
            }
        } else if !viewModel.hasTemplate {
            StarterPickerView(viewModel: viewModel)
        } else {
            content()
        }
    }

    @ViewBuilder
    private var banners: some View {
        // The language page has the bar under its top; the other views here.
        if !viewModel.showsLanguagePage || !viewModel.isLoaded, let context = viewModel.versionContext, !context.canEditScreenshots {
            SentVersionBar(
                app: viewModel.app, context: context, page: .screenshots,
                waiting: viewModel.waitingSuggestionCount, shots: viewModel.waitingShotCount
            )
            .padding(.horizontal, Spacing.large)
            .padding(.vertical, Spacing.small)
        }
        if let banner = viewModel.banner {
            Banner(kind: .partialFailure, title: banner.title, message: banner.message, isInline: true) {
                Button("Show") { viewModel.openViewer(banner.first) }
                    .accessibilityIdentifier("screenshots.banner.show")
            }
            .accessibilityIdentifier("screenshots.banner.failedChecks")
        }
        ForEach(viewModel.studio.recaptureRequests) { request in
            RecaptureRequestBanner(studio: viewModel.studio, request: request)
        }
        if let notice = viewModel.notice {
            Banner(kind: .info, title: notice) {
                Button {
                    viewModel.notice = nil
                } label: {
                    Image(systemName: "xmark")
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(Text("Dismiss"))
            }
            .accessibilityIdentifier("screenshots.notice")
        }
        if viewModel.isLoaded, let message = viewModel.errorMessage {
            Banner(kind: .apiError, title: String(localized: "Couldn’t load the current screenshots", comment: "kind:banner · Screenshots"), message: message) {
                Button("Try Again") {
                    Task { await viewModel.load() }
                }
            }
            .accessibilityIdentifier("screenshots.error")
        }
    }

    /// Over the App Store preview: back to the language page.
    private var backBar: some View {
        HStack {
            backButton
            Spacer()
        }
        .padding(.horizontal, Spacing.large)
        .padding(.top, Spacing.small)
    }

    private var backButton: some View {
        Button {
            viewModel.showsLanguagePage = true
        } label: {
            Label("Screenshots", systemImage: "chevron.backward")
        }
        .buttonBorderShape(.capsule)
        .help("Each language's screenshots, with their suggested captions")
        .accessibilityIdentifier("screenshots.backToPage")
    }

    private var isScopePresented: Binding<Bool> {
        Binding {
            viewModel.scopeDraft != nil
        } set: { isPresented in
            if !isPresented { viewModel.scopeDraft = nil }
        }
    }
}
