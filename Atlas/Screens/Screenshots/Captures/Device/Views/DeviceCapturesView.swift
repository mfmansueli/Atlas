//
//  DeviceCapturesView.swift
//  Atlas
//

import SwiftUI
import UniformTypeIdentifiers

/// The Captures page of an app on Apple Watch or Apple Vision Pro (board
/// 117, README-DS §32): what becomes of a capture with Import Captures…, or
/// the screenshots Atlas just made, waiting for Use. Files can be dropped
/// anywhere on it.
struct DeviceCapturesView: View {
    @Bindable var viewModel: ScreenshotsViewModel

    @State private var isTargeted = false
    @State private var asksToDiscard = false

    private var model: DeviceCapturesViewModel { viewModel.deviceCaptures }

    var body: some View {
        @Bindable var captures = viewModel.captures
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.large) {
                header
                if let draft = model.draft {
                    DeviceCaptureResultsCard(viewModel: viewModel, draft: draft)
                } else {
                    DeviceCapturesEmptyCard(viewModel: viewModel, isTargeted: isTargeted)
                }
            }
            .padding(.horizontal, Spacing.xLarge)
            .padding(.vertical, Spacing.medium)
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
        .leavesChatRoom()
        .dropDestination(for: URL.self) { urls, _ in
            guard viewModel.canEditShots, model.draft == nil, !urls.isEmpty else { return false }
            Task { await model.open(urls) }
            return true
        } isTargeted: { isTargeted = $0 && viewModel.canEditShots && model.draft == nil }
        .fileImporter(
            isPresented: $captures.isImporterPresented, allowedContentTypes: [.png, .jpeg, .folder], allowsMultipleSelection: true
        ) { result in
            guard case let .success(urls) = result else { return }
            Task { await model.open(urls, securityScoped: true) }
        }
        .modifier(DeviceCaptureSheets(viewModel: viewModel))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("captures.device")
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Spacing.tiny) {
            Button(action: goBack) {
                Label(String(localized: "Screenshots", comment: "kind:segment · Screenshots page"), systemImage: "chevron.backward")
            }
            .plainButton()
            .accessibilityIdentifier("screenshots.backToPage")
            .confirmationDialog(discardTitle, isPresented: $asksToDiscard) {
                Button(String(localized: "Discard", comment: "kind:button"), role: .destructive) {
                    model.discardDraft()
                    viewModel.showsLanguagePage = true
                }
                Button(String(localized: "Keep Editing", comment: "kind:confirmation"), role: .cancel) {}
            }
            Text(String(localized: "Captures", comment: "kind:section-title"))
                .atlasTextStyle(.title2)
                .accessibilityAddTraits(.isHeader)
            Text(model.subtitle)
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// Nothing the draft has is stored, so only captions written here are
    /// worth asking about.
    private func goBack() {
        if let draft = model.draft, draft.editedCount > 0 {
            asksToDiscard = true
        } else {
            model.discardDraft()
            viewModel.showsLanguagePage = true
        }
    }

    private var discardTitle: String {
        let count = model.draft?.editedCount ?? 0
        return count == 1
            ? String(localized: "Discard the caption you wrote?", comment: "kind:confirmation · Captures, leaving before Use")
            : String(localized: "Discard the \(count) captions you wrote?", comment: "kind:confirmation · Captures, leaving before Use")
    }
}
