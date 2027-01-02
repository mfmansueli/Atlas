//
//  PageTestVersionFiles.swift
//  Atlas
//

import SwiftUI

/// A version's screenshots and App Previews for one device, in every
/// language or in one.
struct PageTestVersionFiles: View {
    @Bindable var editor: PageTestVersionEditor

    private var language: String {
        editor.locale.map(PageTestRun.languageName) ?? String(localized: "every language", comment: "kind:label · page test, inside a sentence")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            WrappingRow(spacing: Spacing.medium) {
                Picker(String(localized: "Language", comment: "kind:label"), selection: $editor.locale) {
                    Text("Every Language", comment: "kind:menu-item · page test").tag(String?.none)
                    Divider()
                    ForEach(editor.languages, id: \.self) { code in
                        Text(PageTestRun.languageName(code)).tag(String?.some(code))
                    }
                }
                .fixedSize()
                .accessibilityIdentifier("pageTest.version.language")
                Picker(String(localized: "Device", comment: "kind:label"), selection: $editor.device) {
                    ForEach(ProductPageDevice.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
                .accessibilityIdentifier("pageTest.version.device")
            }
            strip
            line(.screenshots)
            Divider()
            line(.appPreviews)
        }
        .padding(Spacing.medium)
    }

    @ViewBuilder
    private var strip: some View {
        let files = editor.chosen(.screenshots)
        if !files.isEmpty {
            ScrollView(.horizontal) {
                HStack(spacing: Spacing.xSmall) {
                    ForEach(Array(files.enumerated()), id: \.offset) { index, file in
                        PageShotsTile(
                            url: URL(fileURLWithPath: file.path), aspect: PageShotsTile.aspect(editor.device.displayType),
                            height: Metrics.pageTestStripHeight, isOwn: false,
                            label: String(localized: "Screenshot \(index + 1)", comment: "kind:accessibility-label · page test, a version’s screenshot")
                        )
                    }
                }
            }
            .environment(\.layoutDirection, .leftToRight)
        }
    }

    /// "5 screenshots" with Choose Files… and Remove.
    private func line(_ media: ProductPageMedia) -> some View {
        WrappingRow(spacing: Spacing.small) {
            Text(summary(media))
                .atlasTextStyle(.callout)
                .growsInRow(minWidth: Metrics.pageTestTextMinWidth)
                .accessibilityIdentifier("pageTest.version.\(media.rawValue)")
            if !editor.chosen(media).isEmpty {
                Button(String(localized: "Remove", comment: "kind:button")) { editor.remove(media) }
                    .plainButton()
                    .accessibilityLabel(Text(
                        media == .screenshots ? String(localized: "Remove the screenshots", comment: "kind:accessibility-label · page test")
                            : String(localized: "Remove the App Previews", comment: "kind:accessibility-label · page test")
                    ))
            }
            Button(
                media == .screenshots
                    ? String(localized: "Choose Files…", comment: "kind:button")
                    : String(localized: "Choose App Previews…", comment: "kind:button")
            ) { choose(media) }
                .buttonStyle(.bordered)
                .disabled(editor.isReading)
                .accessibilityIdentifier("pageTest.version.choose.\(media.rawValue)")
        }
    }

    private func choose(_ media: ProductPageMedia) {
        switch media {
        case .screenshots:
            guard let urls = ProductPageScreenshotFilePanel.choose(pageName: editor.title, language: language, device: editor.device) else { return }
            editor.addScreenshots(urls)
        case .appPreviews:
            guard let urls = ProductPageVideoFilePanel.choose(pageName: editor.title, language: language, device: editor.device) else { return }
            Task { await editor.addAppPreviews(urls) }
        }
    }

    private func summary(_ media: ProductPageMedia) -> String {
        let count = editor.chosen(media).count
        if count == 0 {
            if editor.usesAll(media) {
                return media == .screenshots
                    ? String(localized: "The screenshots for every language", comment: "kind:label · page test, a language without its own")
                    : String(localized: "The App Previews for every language", comment: "kind:label · page test, a language without its own")
            }
            return media == .screenshots
                ? String(localized: "Your page’s screenshots", comment: "kind:label · page test, a version without its own")
                : String(localized: "Your page’s App Previews", comment: "kind:label · page test, a version without its own")
        }
        return switch (media, count) {
        case (.screenshots, 1): String(localized: "1 screenshot", comment: "kind:label · page test, a count")
        case (.screenshots, _): String(localized: "\(count) screenshots", comment: "kind:label · page test, a count")
        case (.appPreviews, 1): String(localized: "1 App Preview", comment: "kind:label · page test, a count")
        case (.appPreviews, _): String(localized: "\(count) App Previews", comment: "kind:label · page test, a count")
        }
    }
}
