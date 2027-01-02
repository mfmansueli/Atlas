//
//  PageTestUseSheet.swift
//  Atlas
//

import SwiftUI

/// Use Version B… (te-apply, 560 pt): what changes on the page, what
/// doesn't, and the version being prepared, which gets it too unless it's
/// unchecked. Apple has no way back, so it says so first.
struct PageTestUseSheet: View {
    let model: PageTestModel
    let test: PageTestAtApple
    let version: PageTestVersionAtApple
    @State private var includesNext = true

    private var title: String { test.title(of: version) }
    private var isSending: Bool { model.promotion?.isSending == true }

    /// The version being prepared didn't get it.
    private var missed: (version: StorePageVersion, copy: AppleErrorCopy)? {
        if case let .missed(next, copy)? = model.promotion?.outcome { (next, copy) } else { nil }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.large) {
            if let missed {
                Text("\(title) is on your page", comment: "kind:sheet-title · page test, the variable is “Version B”")
                    .atlasTextStyle(.title3)
                    .accessibilityAddTraits(.isHeader)
                ErrorCopyMessage(copy: missed.copy)
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier("pageTest.useSheet.missed")
            } else {
                VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                    Text("Use \(title) on your page?", comment: "kind:sheet-title · page test; “Use Version B on your page?”")
                        .atlasTextStyle(.title3)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("pageTest.useSheet.title")
                    Text(PageTestModel.useText(version))
                        .atlasTextStyle(.callout)
                        .foregroundStyle(Palette.label2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                FittingScrollView(maxHeight: Metrics.pageTestSheetListHeight) { groups }
                if case let .failed(copy)? = model.promotion?.outcome {
                    ErrorCopyMessage(copy: copy)
                        .accessibilityElement(children: .contain)
                        .accessibilityIdentifier("pageTest.useSheet.failed")
                }
            }
            buttons
        }
        .padding(Spacing.xLarge)
        .frame(width: Metrics.pageTestUseSheetWidth)
        .interactiveDismissDisabled(isSending || missed != nil)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("pageTest.useSheet")
    }

    private var groups: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            PageTestSheetGroup(title: String(localized: "Changes now", comment: "kind:section-title · page test")) {
                if let media = PageTestModel.mediaText(version) {
                    PageTestSheetLine(symbol: "checkmark.circle", title: media, detail: model.replacesText(version), isLast: false)
                }
                PageTestSheetLine(
                    symbol: "clock", title: String(localized: "The test ends", comment: "kind:label · page test"),
                    detail: String(localized: "Apple allows one version per test", comment: "kind:description · page test")
                )
            }
            if version.treatment.iconName != nil {
                PageTestSheetGroup(title: String(localized: "Doesn’t change", comment: "kind:section-title · page test")) {
                    PageTestSheetLine(
                        symbol: "info.circle", tint: Palette.label2, title: String(localized: "The app’s icon", comment: "kind:label · page test"),
                        detail: String(localized: "Make the new one the default in your next build", comment: "kind:description · page test")
                    )
                }
            }
            if let next = model.snapshot?.preparedVersion {
                PageTestSheetGroup(title: String(localized: "Also use it in", comment: "kind:section-title · page test")) { nextVersion(next) }
            }
        }
    }

    private func nextVersion(_ next: StorePageVersion) -> some View {
        Toggle(isOn: $includesNext) {
            VStack(alignment: .leading, spacing: Spacing.tiny) {
                Text("Version \(next.versionString)", comment: "kind:label · page test, the version being prepared by its number")
                    .atlasTextStyle(.headline)
                Text(PageTestModel.nextVersionText)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .toggleStyle(SubmitCheckboxStyle())
        .padding(Spacing.medium)
        // The checkbox is drawn by hand: said as one, with its state.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Version \(next.versionString)", comment: "kind:label · page test, the version being prepared by its number"))
        .accessibilityHint(Text(PageTestModel.nextVersionText))
        .accessibilityAddTraits(.isToggle)
        .accessibilityValue(Text(verbatim: includesNext ? "1" : "0"))
        .accessibilityAction { if !isSending { includesNext.toggle() } }
        .accessibilityIdentifier("pageTest.useSheet.next")
        .disabled(isSending)
    }

    private var buttons: some View {
        HStack(spacing: Spacing.small) {
            if isSending {
                ProgressView()
                    .controlSize(.small)
                    .accessibilityLabel(Text("Putting \(title) on your page", comment: "kind:accessibility-label · page test"))
                if let pause = model.promotion?.calls.pauseText {
                    Text(pause)
                        .atlasTextStyle(.subheadline)
                        .foregroundStyle(Palette.label2)
                }
            }
            Spacer(minLength: 0)
            if missed != nil {
                Button(String(localized: "Done", comment: "kind:button")) { Task { await model.finishUsing() } }
                    .secondaryButton()
                    .keyboardShortcut(.cancelAction)
                    .disabled(isSending)
                    .accessibilityIdentifier("pageTest.useSheet.done")
                Button(String(localized: "Try Again", comment: "kind:button")) { Task { await model.tryNextAgain(version, in: test) } }
                    .primaryButton(isDefault: true)
                    .disabled(isSending)
                    .accessibilityIdentifier("pageTest.useSheet.tryAgain")
            } else {
                Button(String(localized: "Cancel", comment: "kind:button")) { model.closeSheet() }
                    .secondaryButton()
                    .keyboardShortcut(.cancelAction)
                    .disabled(isSending)
                    .accessibilityIdentifier("pageTest.useSheet.cancel")
                Button(String(localized: "Use \(title)", comment: "kind:button · page test, “Use Version B”")) {
                    Task { await model.use(version, in: test, andNext: includesNext) }
                }
                .primaryButton(isDefault: true)
                .disabled(isSending || model.snapshot?.liveVersion == nil)
                .accessibilityIdentifier("pageTest.useSheet.confirm")
            }
        }
    }
}
