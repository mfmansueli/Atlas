//
//  DeviceCaptureCaptionSheet.swift
//  Atlas
//

import SwiftUI

/// Edit Caption… and Write Caption… on a screenshot Atlas just made: the
/// text with the screenshot above it, drawn as it's typed. It changes the
/// draft only.
struct DeviceCaptureCaptionSheet: View {
    @Bindable var model: DeviceCapturesViewModel
    let item: DeviceCaptureDraft.Item

    @State private var headline: String
    @FocusState private var isFocused: Bool

    init(model: DeviceCapturesViewModel, item: DeviceCaptureDraft.Item) {
        self.model = model
        self.item = item
        _headline = State(initialValue: item.headline)
    }

    var body: some View {
        let preview = model.preview(of: item, headline: headline)
        let width = Metrics.captureCaptionSheetWidth - Spacing.xLarge * 2
        VStack(alignment: .leading, spacing: Spacing.medium) {
            VStack(alignment: .leading, spacing: Spacing.tiny) {
                Text(item.hasCaption ? editTitle : writeTitle)
                    .atlasTextStyle(.title2)
                    .accessibilityAddTraits(.isHeader)
                Text(String(localized: "From \(item.file.fileName)", comment: "kind:label · Captures, the file a screenshot is made from"))
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
            }
            DeviceCaptureResultPicture(item: item, preview: preview, size: CGSize(width: width, height: (width * 9 / 16).rounded()))
            TextField(
                String(localized: "Caption", comment: "kind:section-title"), text: $headline,
                prompt: Text(String(localized: "What this screen does for people", comment: "kind:placeholder · a screenshot’s caption")), axis: .vertical
            )
            .textFieldStyle(.roundedBorder)
            .lineLimit(1...3)
            .focused($isFocused)
            .onSubmit(save)
            .accessibilityIdentifier("captures.device.caption.field")
            if preview?.hasCaptionProblem == true {
                InlineMessage.warning(String(
                    localized: "Too long for this template. Make it shorter.", comment: "kind:error · Captures, a caption that doesn’t fit"
                ))
            }
            let issues = StoreTextGuidelineCheck.issues(inCaption: headline, subhead: "")
            if !issues.isEmpty { InlineMessage.warning(issues.map(\.message).joined(separator: "\n")) }
            HStack(spacing: Spacing.small) {
                Spacer()
                Button(String(localized: "Cancel", comment: "kind:button"), role: .cancel) { model.captionItem = nil }
                    .secondaryButton()
                    .keyboardShortcut(.cancelAction)
                Button(String(localized: "Done", comment: "kind:button"), action: save)
                    .primaryButton(isDefault: true)
                    .accessibilityIdentifier("captures.device.caption.done")
            }
        }
        .padding(Spacing.xLarge)
        .frame(width: Metrics.captureCaptionSheetWidth)
        .onAppear { isFocused = true }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("captures.device.caption.sheet")
    }

    private var editTitle: String { String(localized: "Edit caption", comment: "kind:sheet-title · Captures") }
    private var writeTitle: String { String(localized: "Write a caption", comment: "kind:sheet-title · Captures") }

    private func save() {
        model.draft?.setHeadline(headline, for: item.id)
        model.captionItem = nil
    }
}
