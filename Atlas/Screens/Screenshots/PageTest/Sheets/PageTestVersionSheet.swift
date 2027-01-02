//
//  PageTestVersionSheet.swift
//  Atlas
//

import SwiftUI
import UniformTypeIdentifiers

/// Add Version… and Edit… (not drawn): the icon the version shows, and its
/// screenshots and App Previews by language and device, chosen like a
/// custom product page's. What's left out stays as on the page now.
struct PageTestVersionSheet: View {
    @State private var editor: PageTestVersionEditor
    let model: PageTestModel
    @State private var choosesImage = false

    init(editor: PageTestVersionEditor, model: PageTestModel) {
        _editor = State(initialValue: editor)
        self.model = model
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.large) {
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                Text(editor.title)
                    .atlasTextStyle(.title3)
                    .accessibilityAddTraits(.isHeader)
                Text("What you don’t change stays as on your page now.", comment: "kind:sheet-body · page test, a version")
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            FittingScrollView(maxHeight: Metrics.pageTestSheetListHeight) {
                VStack(alignment: .leading, spacing: Spacing.medium) {
                    PageTestSheetGroup(title: String(localized: "Icon", comment: "kind:section-title · page test")) { icon }
                    PageTestSheetGroup(title: String(localized: "Screenshots and App Previews", comment: "kind:section-title · page test")) {
                        PageTestVersionFiles(editor: editor)
                    }
                }
            }
            buttons
        }
        .padding(Spacing.xLarge)
        .frame(width: Metrics.pageTestSheetWidth)
        .fileImporter(isPresented: $choosesImage, allowedContentTypes: [.png, .jpeg]) { result in
            guard case let .success(url) = result else { return }
            let isScoped = url.startAccessingSecurityScopedResource()
            editor.useImage(at: url)
            if isScoped { url.stopAccessingSecurityScopedResource() }
        }
        .alert(
            editor.problem?.title ?? "", isPresented: Binding { editor.problem != nil } set: { if !$0 { editor.problem = nil } },
            presenting: editor.problem
        ) { _ in
            Button(String(localized: "OK", comment: "kind:button")) { editor.problem = nil }
        } message: { Text($0.message) }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("pageTest.version")
    }

    private var icon: some View {
        HStack(spacing: Spacing.medium) {
            PageTestIconImage(icon: model.icon(of: editor.version), model: model, side: Metrics.pageTestIconSide)
            VStack(alignment: .leading, spacing: Spacing.tiny) {
                Text(editor.version.icon?.name ?? String(localized: "The icon you have", comment: "kind:label · page test, a version’s icon"))
                    .atlasTextStyle(.headline)
                Text(iconDetail)
                    .atlasTextStyle(.subheadline)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: 0)
            Menu(String(localized: "Choose…", comment: "kind:button")) {
                Button(String(localized: "The Icon You Have", comment: "kind:menu-item · page test, a version’s icon")) { editor.useIcon(named: nil) }
                if !editor.icons.isEmpty {
                    Divider()
                    ForEach(editor.icons) { icon in
                        Button(icon.name) { editor.useIcon(named: icon.name) }
                    }
                }
                Divider()
                Button(String(localized: "An Image on This Mac…", comment: "kind:menu-item · page test, a version’s icon")) { choosesImage = true }
            }
            .fixedSize()
            .accessibilityLabel(Text("Choose the icon", comment: "kind:accessibility-label · page test"))
            .accessibilityIdentifier("pageTest.version.icon")
        }
        .padding(Spacing.medium)
    }

    private var iconDetail: String {
        guard let chosen = editor.version.icon else {
            return editor.icons.isEmpty
                ? String(localized: "A new one has to be in your app first.", comment: "kind:description · page test, a version’s icon")
                : String(localized: "Your app has others to try.", comment: "kind:description · page test, a version’s icon")
        }
        return editor.icons.contains { $0.name == chosen.name }
            ? String(localized: "In the app on the App Store", comment: "kind:description · page test, a version’s icon")
            : String(localized: "Not in the app yet, so the test can’t start with it", comment: "kind:description · page test, a version’s icon")
    }

    private var buttons: some View {
        HStack(spacing: Spacing.small) {
            Spacer(minLength: 0)
            Button(String(localized: "Cancel", comment: "kind:button")) { model.sheet = nil }
                .secondaryButton()
                .keyboardShortcut(.cancelAction)
                .accessibilityIdentifier("pageTest.version.cancel")
            Button(
                editor.isNew ? String(localized: "Add Version", comment: "kind:button · page test") : String(localized: "Done", comment: "kind:button")
            ) { model.put(editor.version) }
                .primaryButton(isDefault: true)
                .disabled(editor.version.news.isEmpty || editor.isReading)
                .accessibilityIdentifier("pageTest.version.done")
        }
    }
}
