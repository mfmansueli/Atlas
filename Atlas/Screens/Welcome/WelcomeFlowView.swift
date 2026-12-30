//
//  WelcomeFlowView.swift
//  Atlas
//

import SwiftUI

/// The first run (board 45), in place of the old connect screen: Welcome,
/// with the icon moving in the top half of the window; Get Started opens
/// Connect, which keeps the header at a fifth of the window over the
/// form; Back returns to Welcome. Once the key is saved (board 113): what
/// an own key can't do, then who writes the suggestions, where Back
/// forgets the key and returns to the filled form. Continue hands over to
/// the main window's "Reading your apps…".
struct WelcomeFlowView: View {
    let checker: any KeyChecker
    var notice: String?
    /// DEBUG scenes show the Reduce Motion header without the setting.
    var forcesStill = false
    /// Where Connect looks for a key just downloaded (board 102); nil
    /// doesn't look, and Connect shows its two cards.
    var keyFinder: DownloadsKeyFinder?
    let onConnect: (AppStoreConnectCredentials, KeyAccessCheck) throws -> Void
    /// Back from step 2: the key just saved is forgotten again.
    let onUndoConnect: () -> Void
    /// Continue on step 2: the main window may open.
    let onFinish: () -> Void
    /// Try a Sample App, on Welcome and Connect (README-DS §29).
    var onTrySample: (() -> Void)?
    /// Opened from the sample's Connect Your Account…: Back returns there.
    var onBackToSample: (() -> Void)?

    @State private var stage: WelcomeStage
    /// Kept across Back and Get Started, so what was typed stays.
    @State private var connect: ConnectViewModel
    /// Made when step 2 opens; kept, so a choice survives Back.
    @State private var writer: WriterStepModel?
    @Environment(TranslationPreferences.self) private var translation: TranslationPreferences?
    @Environment(KeyAssistantController.self) private var keyAssistant: KeyAssistantController?
    @Environment(ClaudeCodeLauncher.self) private var launcher: ClaudeCodeLauncher?

    init(
        checker: any KeyChecker,
        notice: String? = nil,
        stage: WelcomeStage? = nil,
        viewModel: ConnectViewModel? = nil,
        forcesStill: Bool = false,
        keyFinder: DownloadsKeyFinder? = nil,
        defaults: UserDefaults? = nil,
        writer: WriterStepModel? = nil,
        onConnect: @escaping (AppStoreConnectCredentials, KeyAccessCheck) throws -> Void,
        onUndoConnect: @escaping () -> Void = {},
        onFinish: @escaping () -> Void = {},
        onTrySample: (() -> Void)? = nil,
        onBackToSample: (() -> Void)? = nil
    ) {
        self.checker = checker
        self.notice = notice
        self.forcesStill = forcesStill
        self.keyFinder = keyFinder
        self.onConnect = onConnect
        self.onUndoConnect = onUndoConnect
        self.onFinish = onFinish
        self.onTrySample = onTrySample
        self.onBackToSample = onBackToSample
        _stage = State(initialValue: stage ?? WelcomeStage.initial(hasNotice: notice != nil || onBackToSample != nil))
        _connect = State(initialValue: viewModel ?? ConnectViewModel(checker: checker, defaults: defaults, onConnect: onConnect))
        _writer = State(initialValue: writer)
    }

    var body: some View {
        GeometryReader { geometry in
            let layout = WelcomeLayout(windowSize: geometry.size)
            VStack(spacing: 0) {
                WelcomeHeader(
                    style: stage == .welcome ? .large : .compact,
                    markSize: stage == .welcome ? layout.largeMarkSize : layout.compactMarkSize,
                    forcesStill: forcesStill
                )
                .frame(height: stage == .welcome ? layout.largeHeaderHeight : layout.compactHeaderHeight)
                switch stage {
                case .welcome:
                    WelcomeIntro(layout: layout, onGetStarted: { go(to: .connect) }, onTrySample: onTrySample)
                        .transition(.opacity)
                case .connect:
                    ConnectView(
                        viewModel: connect, keyFinder: keyFinder, notice: notice, onBack: onBackToSample ?? { go(to: .welcome) },
                        backsToSample: onBackToSample != nil, onTrySample: onBackToSample == nil ? onTrySample : nil, layout: layout
                    )
                    .transition(.opacity)
                case let .limits(check):
                    KeyLimitsStep(check: check, layout: layout) { go(to: .writer) }
                        .transition(.opacity)
                case .writer:
                    if let writer {
                        WriterStep(model: writer, layout: layout, onBack: undoConnect, onContinue: onFinish)
                            .transition(.opacity)
                    }
                }
            }
        }
        .ignoresSafeArea(.container, edges: .top)
        .toolbar(removing: .title)
        .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
        .navigationTitle("Atlas")
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(identifier)
        .onChange(of: connect.connected) { _, connected in
            if let connected { go(to: .next(after: connected)) }
        }
        .onChange(of: stage, initial: true) { prepareWriter() }
    }

    private var identifier: String {
        switch stage {
        case .welcome: "welcome.view"
        case .connect: "connect.view"
        case .limits, .writer: "setup.view"
        }
    }

    /// Step 2 opens on what's on this Mac.
    private func prepareWriter() {
        guard stage == .writer, writer == nil, let translation, let keyAssistant else { return }
        let found = ConnectableAssistant.allCases.first { AssistantConnector.shared.isInstalled($0, launcher: launcher) }
        writer = WriterStepModel(foundAssistant: found?.title, apple: .shared, translation: translation, keyAssistant: keyAssistant)
    }

    private func undoConnect() {
        onUndoConnect()
        go(to: .connect)
    }

    private func go(to stage: WelcomeStage) {
        withAnimation(MotionTiming.base.animation) { self.stage = stage }
    }
}

#Preview {
    WelcomeFlowView(checker: LiveKeyChecker()) { _, _ in }
        .frame(width: 1200, height: 780)
}
