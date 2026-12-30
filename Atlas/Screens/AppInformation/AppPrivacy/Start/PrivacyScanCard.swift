//
//  PrivacyScanCard.swift
//  Atlas
//

import SwiftUI

/// "Scan with an assistant": what the assistant reads, and Start Scan,
/// which starts Claude Code once its helper is saved. Without it: whether
/// an assistant is connected, how to connect Claude Code when none is, and
/// the prompt to paste.
struct PrivacyScanCard: View {
    let viewModel: AppPrivacyViewModel
    @Environment(MCPServerController.self) private var assistants
    @Environment(ClaudeCodeLauncher.self) private var launcher

    var body: some View {
        let session = assistants.sessions.first
        VStack(alignment: .leading, spacing: Spacing.medium) {
            HStack(alignment: .firstTextBaseline) {
                Text("Scan with an assistant")
                    .font(.title3.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: Spacing.small)
                if let session {
                    AssistantChip(name: session.displayName)
                } else if launches {
                    AssistantChip(name: MCPClientKind.claudeCode.title, monogram: "CC")
                } else {
                    AssistantChip(name: String(localized: "Not connected"), monogram: "CC")
                }
            }
            Text("Your assistant reads \(viewModel.appShortName)’s code, privacy manifests, dependencies, Info.plist and entitlements, then suggests answers with evidence. You review each one here.")
                .font(.callout)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
            if launches {
                launch
            } else {
                pasted(session)
            }
        }
        .padding(Spacing.large)
        .background(Palette.raised, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder(Palette.separator, lineWidth: 1))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("appInformation.appPrivacy.scanCard")
    }

    // MARK: - Started by Atlas

    /// Atlas can start Claude Code, or did.
    private var launches: Bool { launcher.canStart || launched != nil }

    private var launched: ClaudeCodeRun? {
        launcher.latestRun(appID: viewModel.app.id, purpose: .privacyScan)
    }

    private var launch: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            if let launched, launched.isActive || launched.failure != nil || !launched.denials.isEmpty {
                ClaudeCodeRunStatusView(run: launched)
            }
            HStack(spacing: Spacing.small) {
                // Starts AI work inside the page: secondary, sparkles and a
                // purple label (README — Design system §4).
                Button(action: startScan) { AIStartLabel(String(localized: "Start Scan")) }
                    .buttonStyle(.bordered)
                    .disabled(launched?.isActive == true || !launcher.canStart)
                    .accessibilityIdentifier("appInformation.appPrivacy.startScan")
                Button("Copy Prompt") { viewModel.copyPrompt() }
                    .accessibilityIdentifier("appInformation.appPrivacy.copyPrompt")
                Spacer(minLength: 0)
            }
            Text(launchNote)
                .font(.subheadline)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var launchNote: String {
        guard let folder = launcher.projectFolder(for: viewModel.app.id) else {
            return String(localized: "Atlas starts Claude Code in \(viewModel.appShortName)’s project folder, which it asks for once.")
        }
        return String(localized: "Starts Claude Code in \(ProjectFolderPath.abbreviated(folder)). Answers appear here as they come.")
    }

    private func startScan() {
        guard !SampleGuide.stops(.privacyScan, appID: viewModel.app.id) else { return }
        let prompt = viewModel.scanPrompt
        let app = viewModel.app
        Task { await launcher.start(.privacyScan, appID: app.id, appName: app.name, prompt: prompt) }
    }

    // MARK: - Pasted

    private func pasted(_ session: MCPClientSession?) -> some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            PrivacyAssistantStatusLine(session: session, isEnabled: assistants.isEnabled, appName: viewModel.appShortName)
            if session == nil {
                step(String(localized: "1 · Connect Claude Code, in \(viewModel.appShortName)’s folder"))
                PrivacyCopyableBlock(text: connectCommand, buttonTitle: String(localized: "Copy"), isProminent: false, id: "connectCommand") {
                    copyConnectCommand()
                }
                step(String(localized: "2 · Then paste this prompt"))
            }
            PrivacyCopyableBlock(text: viewModel.scanPrompt, buttonTitle: String(localized: "Copy Prompt"), isProminent: true, id: "prompt") {
                viewModel.copyPrompt()
            }
            if viewModel.isWaitingForScan {
                HStack(spacing: Spacing.small) {
                    ProgressView()
                        .controlSize(.small)
                        .accessibilityHidden(true)
                    Text("Copied. Waiting for \(session?.displayName ?? MCPClientKind.claudeCode.title) to scan…")
                        .font(.callout)
                        .foregroundStyle(Palette.label2)
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("appInformation.appPrivacy.waiting")
            }
            ClaudeCodeLaunchHint(client: session?.displayName ?? MCPClientKind.claudeCode.title)
        }
    }

    private func step(_ title: String) -> some View {
        Text(title)
            .font(.callout.weight(.semibold))
    }

    /// The pairing command, with the token shortened until Copy makes one.
    private var connectCommand: String {
        if let pairing = assistants.pendingPairing, pairing.kind == .claudeCode {
            let token = MCPAccessToken.abbreviated(pairing.token)
            return MCPClientKind.claudeCode.setupSnippet(token: token, url: assistants.url, bridgePath: MCPEndpoint.bridgePath)
        }
        return MCPClientKind.claudeCode.setupSnippet(token: MCPAccessToken.prefix + "…", url: assistants.url, bridgePath: MCPEndpoint.bridgePath)
    }

    /// Copy: a pairing for Claude Code (its own token), the full command on
    /// the pasteboard, and the server waits for it as the Settings sheet does.
    private func copyConnectCommand() {
        if assistants.pendingPairing?.kind != .claudeCode {
            assistants.beginPairing(kind: .claudeCode)
        }
        guard let snippet = assistants.pairingSnippet else { return }
        viewModel.copyCommand(snippet)
        assistants.markPairingCopied()
    }
}
