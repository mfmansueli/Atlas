//
//  ScreenshotsPreviewSheet.swift
//  Atlas
//

import SwiftUI

/// Preview's sheet (board 93A, README-DS §17): "On the App Store", the
/// language and device, Now · Suggested, and the App Store page as people
/// see it, scrolling inside. Read only. Done, Esc or Space close it; it
/// never grows taller than the window.
struct ScreenshotsPreviewSheet: View {
    @Bindable var viewModel: ScreenshotsViewModel
    let locale: StoreLocale

    /// The window's height, so the sheet fits it.
    @State private var windowHeight = SheetParentHeightReader.currentWindowHeight()

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                ScreenshotsStorePageMock(
                    viewModel: viewModel, locale: locale, showsSuggested: viewModel.showsSuggestedCaptions,
                    displayType: viewModel.displayType
                )
                // Room for the page's shadow.
                .padding(Spacing.tiny)
                .padding(.horizontal, Spacing.large)
                .padding(.bottom, Spacing.large)
            }
            .accessibilityIdentifier("screenshots.preview.scroll")
            Divider()
            footer
        }
        .frame(width: Metrics.screenshotsPreviewSheetWidth, height: height)
        .background { SheetParentHeightReader(height: $windowHeight) }
        .onExitCommand(perform: close)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("On the App Store", comment: "kind:label"))
        .accessibilityIdentifier("screenshots.preview")
    }

    /// The sheet's height: the most it takes, less the margin a short
    /// window keeps (512 pt in a 560 pt window).
    private var height: CGFloat {
        let window = windowHeight ?? Metrics.minimumWindowHeight
        return min(Metrics.screenshotsPreviewSheetMaxHeight, window - Metrics.screenshotsPreviewSheetWindowMargin)
    }

    private var subtitle: ScreenshotsPreviewSubtitle {
        ScreenshotsPreviewSubtitle(locale: locale, device: viewModel.viewState.device, showsSuggested: viewModel.showsSuggestedCaptions)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.tiny) {
            HStack(spacing: Spacing.small) {
                Text("On the App Store", comment: "kind:title")
                    .atlasTextStyle(.title2)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("screenshots.preview.title")
                Picker(String(localized: "Preview", comment: "kind:label · Now or Suggested"), selection: $viewModel.showsSuggestedCaptions) {
                    Text("Now", comment: "kind:segment").tag(false)
                    Text("Suggested", comment: "kind:segment").tag(true)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
                .accessibilityIdentifier("screenshots.preview.mode")
            }
            // Under the title, the whole width: a German subtitle fits too.
            Text(verbatim: subtitle.text)
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("screenshots.preview.subtitle")
        }
        .padding([.horizontal, .top], Spacing.xLarge)
        .padding(.bottom, Spacing.medium)
    }

    private var footer: some View {
        HStack(spacing: Spacing.small) {
            Text("Space or Esc closes it.", comment: "kind:label · Preview sheet's footer")
                .atlasTextStyle(.subheadline)
                .foregroundStyle(Palette.label2)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(String(localized: "Done", comment: "kind:button"), action: close)
                .primaryButton(isDefault: true)
                .accessibilityIdentifier("screenshots.preview.done")
        }
        .padding(Spacing.large)
        .background { closeKeys }
    }

    /// Space and Esc as key equivalents, so they close the sheet whichever
    /// control has the keyboard focus (a focused Now · Suggested would
    /// otherwise take Space).
    private var closeKeys: some View {
        ZStack {
            Button(String(localized: "Close", comment: "kind:button"), action: close)
                .keyboardShortcut(.space, modifiers: [])
            Button(String(localized: "Close", comment: "kind:button"), action: close)
                .keyboardShortcut(.cancelAction)
        }
        .frame(width: 0, height: 0)
        .opacity(0)
        .accessibilityHidden(true)
    }

    private func close() {
        viewModel.viewState.isPreviewPresented = false
    }
}
