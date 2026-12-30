//
//  TranslateMissingSheet.swift
//  Atlas
//

import AppKit
import SwiftUI

/// "Translate missing fields": the provider, tone, terms not to translate,
/// which fields, and the locales with how many fields each. Translate
/// closes the sheet and runs the batch in the progress banner. With the
/// assistant as provider, Atlas starts Claude Code when its helper
/// is saved, and otherwise hands over a prompt and waits.
struct TranslateMissingSheet: View {
    let viewModel: StorePageViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(MCPServerController.self) private var assistants
    @Environment(TranslationPreferences.self) private var preferences
    @Environment(ClaudeCodeLauncher.self) private var launcher
    /// Nil in previews and scenes without the app's gate.
    @Environment(ProGate.self) private var pro: ProGate?
    @State private var newTerm = ""
    @State private var launchedRunID: ClaudeCodeRun.ID?

    private var translation: TranslateMissingViewModel { viewModel.translation }

    var body: some View {
        @Bindable var translation = translation
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                Text(translation.isSendingWhatsNew ? "Send What’s New to every locale" : "Translate Missing Fields")
                    .font(.title2.weight(.semibold))
                Text(translation.selectedPlan.summary)
                    .font(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(Palette.label2)
            }
            .padding([.horizontal, .top], Spacing.xLarge)
            .padding(.bottom, Spacing.medium)
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.medium) {
                    providers
                    if translation.provider == .assistant, launcher.canStart || launched != nil {
                        ClaudeCodeLaunchPanel(
                            run: launched,
                            appID: viewModel.app.id,
                            appName: viewModel.app.name,
                            explanation: String(localized: """
                            Claude Code gives each language its own native-speaker writer. Each language’s suggestions \
                            show on its page as soon as it’s done.
                            """, comment: "kind:body"),
                            onRetried: { launchedRunID = $0 },
                            identifierPrefix: "storePage.translate"
                        )
                    } else if translation.provider == .assistant, assistants.isRunning {
                        AssistantTranslatePanel(
                            prompt: assistantPrompt,
                            clientName: assistantName,
                            isCopied: translation.isAssistantPromptCopied
                        )
                    } else if let message = translation.setupMessage {
                        Banner(kind: .rateLimited, title: message) {
                            SettingsLink {
                                Text("Open Settings…")
                            }
                        }
                        .padding(.horizontal, -Spacing.large)
                        .padding(.vertical, -Spacing.small)
                        .accessibilityIdentifier("storePage.translate.setup")
                    }
                    if translation.provider != .assistant {
                        toneAndGlossary
                        availabilityMessages
                        locales
                        Text("You accept or dismiss each one. Accepted text stays tagged “machine-translated” until reviewed.")
                            .font(.footnote)
                            .foregroundStyle(Palette.label2)
                    }
                }
                .padding(.horizontal, Spacing.xLarge)
                .padding(.bottom, Spacing.medium)
            }
            Divider()
            HStack(spacing: Spacing.small) {
                Spacer()
                Button("Cancel", role: .cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                if translation.provider == .assistant, launcher.canStart || launched != nil {
                    Button("Copy Prompt", action: copyAssistantPrompt)
                        .accessibilityIdentifier("storePage.translate.copyPrompt")
                    if launched?.isActive == true {
                        Button("Done") { dismiss() }
                            .buttonStyle(.borderedProminent)
                            .keyboardShortcut(.defaultAction)
                    } else {
                        Button("Start Claude Code") { needingPro(startClaudeCode) }
                            .buttonStyle(.borderedProminent)
                            .keyboardShortcut(.defaultAction)
                            .accessibilityIdentifier("storePage.translate.startClaudeCode")
                    }
                } else if translation.provider == .assistant {
                    Button(translation.isAssistantPromptCopied ? "Waiting for \(assistantName)…" : "Copy Prompt") {
                        needingPro(copyAssistantPrompt)
                    }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
                    // Stays prominent while waiting, as the design draws it;
                    // clicking again copies the prompt again.
                    .disabled(!assistants.isRunning)
                    .accessibilityIdentifier("storePage.translate.copyPrompt")
                } else {
                    Button(translation.startTitle) {
                        needingPro { viewModel.startTranslation() }
                    }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
                    .disabled(!translation.canStart)
                    .accessibilityIdentifier("storePage.translate.start")
                }
            }
            .padding(Spacing.large)
        }
        .frame(width: 640, height: translation.provider == .assistant ? 560 : 680)
        .onAppear {
            translation.applySettings(provider: preferences.provider, glossary: preferences.glossary, aiProvider: preferences.aiProviderSetup())
        }
        .task { await translation.checkAvailability() }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("storePage.translateSheet")
    }

    private var providers: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            sectionTitle("Provider")
            VStack(spacing: 0) {
                ForEach(TranslationProvider.allCases) { provider in
                    TranslateProviderRow(
                        provider: provider,
                        isSelected: translation.provider == provider,
                        title: provider.title(vendor: preferences.vendor)
                    ) {
                        translation.provider = provider
                    }
                    if provider != TranslationProvider.allCases.last {
                        Divider()
                    }
                }
            }
            .background(Palette.raised, in: RoundedRectangle(cornerRadius: Radius.banner, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Radius.banner, style: .continuous).strokeBorder(Palette.separator, lineWidth: 1))
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text("Translation provider"))
        }
    }

    private var toneAndGlossary: some View {
        @Bindable var translation = translation
        return HStack(alignment: .top, spacing: Spacing.medium) {
            VStack(alignment: .leading, spacing: Spacing.xSmall) {
                sectionTitle("Tone")
                Picker("Tone", selection: $translation.glossary.tone) {
                    ForEach(TranslationTone.allCases) { tone in
                        Text(tone.title).tag(tone)
                    }
                }
                .labelsHidden()
                .frame(maxWidth: .infinity)
                sectionTitle("Fields")
                    .padding(.top, Spacing.xxSmall)
                Picker("Fields", selection: $translation.field) {
                    Text("Every field in scope").tag(ListingField?.none)
                    Divider()
                    ForEach(translation.fieldOptions) { field in
                        Text(field.title).tag(Optional(field))
                    }
                }
                .labelsHidden()
                .frame(maxWidth: .infinity)
                .accessibilityLabel(Text("Fields"))
                .accessibilityIdentifier("storePage.translate.field")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            VStack(alignment: .leading, spacing: Spacing.xSmall) {
                sectionTitle("Don’t translate")
                FlowLayout(spacing: Spacing.xxSmall) {
                    ForEach(translation.glossary.terms, id: \.self) { term in
                        GlossaryTermChip(term: term) {
                            translation.glossary.remove(term)
                        }
                    }
                    TextField("Add term", text: $newTerm)
                        .textFieldStyle(.roundedBorder)
                        .controlSize(.regular)
                        .frame(width: 100)
                        .onSubmit {
                            translation.glossary.add(newTerm)
                            newTerm = ""
                        }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder
    private var availabilityMessages: some View {
        if translation.provider == .appleTranslation {
            let needed = translation.localesNeedingDownload
            if !needed.isEmpty {
                HStack(spacing: Spacing.small) {
                    InlineMessage.warning(
                        String(localized: "Apple Translation needs to download \(ListFormatter.localizedString(byJoining: needed.map(\.name))) first.")
                    )
                    Spacer(minLength: Spacing.small)
                    LanguageDownloadButton(source: translation.plan.sourceLocale, targets: needed) {
                        await translation.checkAvailability()
                    }
                }
                .accessibilityIdentifier("storePage.translate.download")
            }
            let unsupported = translation.unsupportedLocales
            if !unsupported.isEmpty {
                InlineMessage.error(
                    String(localized: "Apple Translation can’t translate into \(ListFormatter.localizedString(byJoining: unsupported.map(\.name))).")
                )
            }
        }
    }

    private var locales: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            sectionTitle("Locales")
            let plan = translation.plan
            VStack(spacing: 0) {
                ForEach(plan.locales) { locale in
                    Toggle(isOn: Binding {
                        translation.isIncluded(locale)
                    } set: {
                        translation.setIncluded(locale, $0)
                    }) {
                        HStack {
                            Text(locale.name)
                                .font(.callout)
                            Spacer()
                            Text(fieldCount(plan.itemCount(in: locale)))
                                .font(.subheadline)
                                .monospacedDigit()
                                .foregroundStyle(Palette.label2)
                        }
                    }
                    .toggleStyle(.checkbox)
                    .padding(.horizontal, Spacing.medium)
                    .frame(minHeight: 32)
                    .accessibilityIdentifier("storePage.translate.locale.\(locale.code)")
                    if locale != plan.locales.last {
                        Divider()
                    }
                }
                if plan.isEmpty {
                    Text("Nothing to translate: every field in scope has text.")
                        .font(.callout)
                        .foregroundStyle(Palette.label2)
                        .padding(Spacing.medium)
                }
            }
            .background(Palette.raised, in: RoundedRectangle(cornerRadius: Radius.banner, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Radius.banner, style: .continuous).strokeBorder(Palette.separator, lineWidth: 1))
        }
    }

    // MARK: - Assistant

    private var assistantPrompt: AssistantTranslatePrompt {
        let plan = translation.selectedPlan
        var fields: [ListingField] = []
        for item in plan.items where !fields.contains(item.key.field) {
            fields.append(item.key.field)
        }
        return AssistantTranslatePrompt(
            appName: viewModel.app.name,
            versionString: viewModel.context?.nextNumber ?? "",
            glossary: translation.glossary,
            locales: plan.locales,
            fields: fields
        )
    }

    /// The assistant that's connected, else the first paired one.
    private var assistantClient: MCPPairedClient? {
        assistants.connectedClients.first ?? assistants.pairedClients.first
    }

    private var assistantName: String {
        assistantClient?.name ?? String(localized: "your assistant")
    }

    /// The run Atlas started from this sheet.
    private var launched: ClaudeCodeRun? { launcher.run(launchedRunID) }

    /// Translating several languages in one step is Pro's (Translate
    /// All); one language at a time stays free. In Free the sheet closes
    /// for the paywall, and comes back once Pro is bought.
    private func needingPro(_ action: @escaping () -> Void) {
        let languages = translation.selectedPlan.locales.count
        guard pro.isFree, languages > 1 else {
            action()
            return
        }
        dismiss()
        Task {
            // One sheet at a time: after this one has left.
            try? await Task.sleep(for: .milliseconds(350))
            pro.require(.translateAll(languages: languages)) { viewModel.handle(.translateMissing) }
        }
    }

    /// Start Claude Code: the request in words, in the app's project folder.
    private func startClaudeCode() {
        guard !SampleGuide.stopsWriting() else { return dismiss() }
        let prompt = assistantPrompt.text
        Task {
            launchedRunID = await launcher.start(.translation, appID: viewModel.app.id, appName: viewModel.app.name, prompt: prompt)
        }
    }

    /// Claude Code takes the slash command; other clients the request in
    /// words.
    private func copyAssistantPrompt() {
        let prompt = assistantPrompt
        let text = assistantClient?.kind == .claudeCode ? prompt.slashCommand : prompt.text
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        translation.isAssistantPromptCopied = true
    }

    private func fieldCount(_ count: Int) -> String {
        count == 1 ? String(localized: "1 field") : String(localized: "\(count) fields")
    }

    private func sectionTitle(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .textCase(.uppercase)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Palette.label2)
    }
}
