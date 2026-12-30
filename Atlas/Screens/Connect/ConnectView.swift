//
//  ConnectView.swift
//  Atlas
//

import SwiftUI
import UniformTypeIdentifiers

/// First launch (and after the last key is removed): asks for a team API
/// key (Issuer ID, Key ID and the `.p8` private key) or the person's own
/// (the `.p8` alone, board 113), checks it with App Store Connect and hands
/// it to `AppSession`, which saves it in the Keychain. "Add Another Key…"
/// shows the same form in a sheet, under the same compact header, with
/// Cancel (the canvas's Welcome `addkey`). Atlas looks in Downloads first
/// (board 102) and asks only for what the file doesn't say; when it can't
/// look, "Before you start" makes the key in three steps and "Then paste it
/// here" takes the three things from it (README-Welcome).
struct ConnectView: View {
    @State private var viewModel: ConnectViewModel
    @State private var isImportingKey = false
    @FocusState private var focusedField: ConnectViewModel.Field?
    /// Shown above the form, e.g. why the saved keys couldn't be loaded.
    private let notice: String?
    /// Set in the "Add Another Key…" sheet.
    private let onCancel: (() -> Void)?
    /// Set under the welcome header (board 45): Back returns to Welcome,
    /// and the header above already shows the icon.
    private let onBack: (() -> Void)?
    /// Back returns to the Sample App, and says so.
    private let backsToSample: Bool
    /// "No key yet? Try a Sample App" under the cards; nil hides it.
    private let onTrySample: (() -> Void)?
    private let startsWithDropHover: Bool
    /// "Add Another Key…" while a team is connected: the team that stays,
    /// which the header names.
    private let keptTeam: String?
    /// DEBUG scenes start the check as the view appears.
    private let startsConnecting: Bool
    /// Under the welcome header the window's size, in the sheet the
    /// sheet's, decides what hides and whether the cards sit side by side
    /// (README-Welcome). Nil shows everything.
    private let layout: WelcomeLayout?
    /// Where to look for a key just downloaded; nil doesn't look.
    private let keyFinder: DownloadsKeyFinder?
    /// "Add a Team Key…": the sheet's title and line for someone whose own
    /// key can't read a page.
    private let asksForTeamKey: Bool

    init(
        checker: any KeyChecker,
        keyKind: AppStoreConnectKeyKind? = nil,
        defaults: UserDefaults? = nil,
        keyFinder: DownloadsKeyFinder? = nil,
        asksForTeamKey: Bool = false,
        notice: String? = nil,
        onCancel: (() -> Void)? = nil,
        onBack: (() -> Void)? = nil,
        keptTeam: String? = nil,
        layout: WelcomeLayout? = nil,
        prefill: (@MainActor (ConnectViewModel) -> Void)? = nil,
        startsConnecting: Bool = false,
        onConnect: @escaping (AppStoreConnectCredentials, KeyAccessCheck) throws -> Void
    ) {
        let viewModel = ConnectViewModel(checker: checker, keyKind: keyKind, defaults: defaults, onConnect: onConnect)
        prefill?(viewModel)
        self.init(
            viewModel: viewModel,
            keyFinder: keyFinder,
            asksForTeamKey: asksForTeamKey,
            notice: notice,
            onCancel: onCancel,
            onBack: onBack,
            keptTeam: keptTeam,
            layout: layout,
            startsConnecting: startsConnecting
        )
    }

    /// With an existing model: under the welcome header, and for DEBUG
    /// scenes and previews, optionally with a file hovering over the drop
    /// zone.
    init(
        viewModel: ConnectViewModel,
        keyFinder: DownloadsKeyFinder? = nil,
        asksForTeamKey: Bool = false,
        notice: String? = nil,
        onCancel: (() -> Void)? = nil,
        onBack: (() -> Void)? = nil,
        backsToSample: Bool = false,
        onTrySample: (() -> Void)? = nil,
        keptTeam: String? = nil,
        layout: WelcomeLayout? = nil,
        showsDropHover: Bool = false,
        startsConnecting: Bool = false
    ) {
        _viewModel = State(initialValue: viewModel)
        self.keyFinder = keyFinder
        self.asksForTeamKey = asksForTeamKey
        self.layout = layout
        self.notice = notice
        self.onCancel = onCancel
        self.onBack = onBack
        self.keptTeam = keptTeam
        self.backsToSample = backsToSample
        self.onTrySample = onTrySample
        startsWithDropHover = showsDropHover
        self.startsConnecting = startsConnecting
    }

    var body: some View {
        Group {
            // "Add Another Key…": the check gets its own step, with Cancel
            // back to the filled form (the canvas's `addkey-check`).
            if let keptTeam, viewModel.isVerifying {
                AddKeyCheckingView(keptTeam: keptTeam, layout: sheetLayout) { viewModel.cancelConnect() }
            } else if isSheet {
                // The sheet draws the welcome's compact header itself; in
                // the window, `WelcomeFlowView` does.
                VStack(spacing: 0) {
                    WelcomeHeader(style: .compact, markSize: sheetLayout.compactMarkSize)
                        .frame(height: sheetLayout.compactHeaderHeight)
                    page
                }
            } else {
                page
            }
        }
        .onChange(of: focusedField) { oldValue, _ in
            if let oldValue { viewModel.leave(oldValue) }
        }
        // After the edit, not inside it: the field only picks up a change
        // made in a later update.
        .onChange(of: viewModel.keyID) { viewModel.uppercaseKeyID() }
        .fileImporter(isPresented: $isImportingKey, allowedContentTypes: [.appStoreConnectPrivateKey, .data]) { result in
            switch result {
            case let .success(url): importKey(at: url)
            case let .failure(error): viewModel.importFailed(error)
            }
        }
        // Choose Another… opens where the found key is.
        .fileDialogDefaultDirectory(viewModel.downloadsKey == nil ? nil : DownloadsKeyFinder.userDownloads)
        .task {
            if startsConnecting { viewModel.startConnect() }
            await viewModel.lookForKey(with: keyFinder)
        }
    }

    private var page: some View {
        SetupStepPage(isShort: !showsExplanations, width: foundState == nil ? SetupStepMetrics.cards : SetupStepMetrics.column) {
            title
            if let notice {
                InlineMessage.warning(notice)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            ConnectKeyKindPicker(selection: $viewModel.keyKind)
                .disabled(viewModel.isVerifying)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let foundState {
                // Atlas looked in Downloads (board 102): one column.
                ConnectFoundKeyForm(
                    viewModel: viewModel, state: foundState, focusedField: $focusedField, showsHints: showsFieldHints,
                    onChooseFile: { isImportingKey = true }, onDrop: importKey(at:)
                )
            } else {
                cards
                // Under the fields, where the person fixes it (board 45).
                if let failure = viewModel.failure {
                    ConnectFailureBanner(failure: failure, kind: viewModel.keyKind) { viewModel.startConnect() }
                }
            }
            if let onTrySample { SampleLinkLine(onTry: onTrySample) }
        } footer: {
            footer
        }
    }

    private var isSheet: Bool { onCancel != nil }

    /// The found-key card's state once Atlas has looked in Downloads, and
    /// for an own key; nil keeps the two cards.
    private var foundState: FoundFileState? { viewModel.foundFileState }

    /// The sheet's layout, or the preferred sheet's when none was given.
    private var sheetLayout: WelcomeLayout {
        layout ?? WelcomeLayout(windowSize: AddKeySheetLayout.preferred)
    }

    /// Below 680 points of height only the steps and the fields stay.
    private var showsExplanations: Bool { layout?.showsConnectExplanations ?? true }

    /// Below 900 points of width the hints beside the field names hide.
    private var showsFieldHints: Bool { layout?.showsFieldHints ?? true }

    /// Under the header: the step (in the sheet, "Another App Store Connect
    /// team"), the title and what the key is for, no tile (the header is
    /// the icon).
    private var title: some View {
        SetupStepTitle(
            eyebrow: eyebrow, title: Text(titleText), subtitle: subtitle, isShort: !showsExplanations, identifier: "connect",
            eyebrowIdentifier: isSheet ? "connect.eyebrow" : "connect.step"
        )
    }

    private var titleText: String {
        if asksForTeamKey { return AddKeyCopy.teamKeyTitle }
        return isSheet ? String(localized: "Add Another Key") : String(localized: "Connect to App Store Connect")
    }

    /// "Step 1 of 2" on first launch; in the sheet, while another team
    /// stays connected, "Another App Store Connect team".
    private var eyebrow: String? {
        guard isSheet else { return String(localized: "Step 1 of 2", comment: "kind:label") }
        guard !asksForTeamKey else { return nil }
        return keptTeam.map { _ in AddKeyCopy.eyebrow }
    }

    /// In the sheet, the team that stays connected and where to switch.
    private var subtitle: Text {
        if asksForTeamKey { return Text(AddKeyCopy.teamKeySubtitle) }
        if viewModel.keyKind == .individual { return Text(OwnKeyCopy.subtitle) }
        if isSheet, let keptTeam { return Text(AddKeyCopy.subtitle(keeping: keptTeam)) }
        // Board 102's shorter line over the found key.
        if foundState != nil { return Text("Atlas uses an App Store Connect key to read your apps and push what you approve.") }
        return Text("Atlas uses an App Store Connect key to read your apps and push what you approve. You do this once.")
    }

    /// Before you start, then the fields: side by side, as in the window
    /// and the "Add Another Key…" sheet's design, one over the other only
    /// in a sheet too narrow for both.
    @ViewBuilder
    private var cards: some View {
        if layout?.placesCardsSideBySide ?? true {
            EqualHeightRow(spacing: Spacing.large) {
                beforeYouStart
                fields
            }
        } else {
            VStack(spacing: Spacing.medium) {
                beforeYouStart
                fields
            }
        }
    }

    private var beforeYouStart: some View {
        ConnectBeforeYouStart(showsExplanation: showsExplanations)
    }

    private var fields: some View {
        ConnectKeyFields(
            viewModel: viewModel,
            focusedField: $focusedField,
            showsExplanation: showsExplanations,
            showsHints: showsFieldHints,
            startsWithDropHover: startsWithDropHover,
            onChooseFile: { isImportingKey = true },
            onDrop: importKey(at:)
        )
    }

    private var footer: some View {
        SetupStepFooter(
            note: String(localized: "The key never leaves this Mac. Every request is signed here and sent straight to Apple."),
            help: String(localized: "Each request uses a 15-minute ES256 token signed on this Mac.")
        ) {
            if let onCancel {
                Button("Cancel", action: onCancel)
                    .keyboardShortcut(.cancelAction)
                    .accessibilityIdentifier("connect.cancelButton")
            }
            if let onBack {
                Button(backsToSample ? SampleText.backToSample : String(localized: "Back"), action: onBack)
                    .keyboardShortcut(.cancelAction)
                    .accessibilityIdentifier("connect.backButton")
            }
            if foundState == .failed {
                // Apple refused the found key's role (board 102, `h-err`).
                Button("Try Again") { viewModel.retryRefusedKey() }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
                    .accessibilityIdentifier("connect.tryAgainButton")
            } else {
                connectButton
            }
        }
    }

    private var connectButton: some View {
        Button {
            viewModel.startConnect()
        } label: {
            HStack(spacing: Spacing.xSmall) {
                // With the found key, its card says the check is running.
                if viewModel.isVerifying, foundState == nil {
                    ProgressView()
                        .controlSize(.small)
                }
                Text(viewModel.isVerifying && foundState == nil ? "Checking…" : "Connect")
            }
            .frame(minWidth: 84)
        }
        .buttonStyle(.borderedProminent)
        .keyboardShortcut(.defaultAction)
        .disabled(!viewModel.canConnect)
        .accessibilityIdentifier("connect.connectButton")
    }

    private func importKey(at url: URL) {
        do {
            try viewModel.importKey(PrivateKeyFileReader.read(url))
        } catch CocoaError.fileReadInapplicableStringEncoding {
            // Not text at all, so certainly not a PEM key.
            viewModel.importKey(ImportedPrivateKey(fileName: url.lastPathComponent, pem: ""))
        } catch {
            viewModel.importFailed(error)
        }
    }
}

#Preview {
    ConnectView(checker: LiveKeyChecker()) { _, _ in }
        .frame(width: 1000, height: 760)
}
