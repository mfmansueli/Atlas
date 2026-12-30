//
//  StorePageMoreMenu.swift
//  Atlas
//

import SwiftUI

/// The ⋯ at the end of the version bar: Coverage, the next version's number,
/// the tools that apply to every language, and the less-used suggestion
/// controls.
struct StorePageMoreMenu: View {
    @Bindable var viewModel: StorePageViewModel

    @Environment(MCPServerController.self) private var assistants

    var body: some View {
        Menu {
            Button("Coverage") {
                viewModel.mode = .coverage
            }
            .accessibilityIdentifier("storePage.more.coverage")
            if viewModel.mode != .inAppTexts, viewModel.tab == .next, viewModel.context?.canChangeNumber == true {
                Button {
                    viewModel.sheet = .changeNumber
                } label: {
                    Text("Change Number…", comment: "kind:button · Store Page’s ⋯ menu, the next version’s number")
                }
                .accessibilityIdentifier("storePage.more.changeNumber")
            }
            if viewModel.isVersionEditable {
                Divider()
                Button("Translate Missing…", systemImage: "translate") {
                    viewModel.presentTranslate()
                }
                .accessibilityIdentifier("storePage.more.translate")
                Menu("Fill") {
                    StorePageFillItems(viewModel: viewModel)
                }
                Menu("Import & Export") {
                    StorePageTransferItems(viewModel: viewModel)
                }
                Menu("Add Locale", systemImage: "plus") {
                    StorePageAddLocaleItems(viewModel: viewModel)
                }
                .disabled(viewModel.addableLocales.isEmpty)
            }
            if let reason = viewModel.context?.lockReason {
                Divider()
                Button {} label: {
                    LockableMenuLabel(title: String(localized: "Translate Missing…", comment: "kind:menu-item"), systemImage: "translate", reason: reason)
                }
                .disabled(true)
                .accessibilityIdentifier("storePage.more.translate")
            }
            if viewModel.mode == .editor, !viewModel.isReading, let locale = viewModel.editorLocale {
                Divider()
                if !viewModel.machineTranslatedFields(in: locale).isEmpty {
                    Button("Mark All Reviewed", systemImage: "checkmark") {
                        viewModel.markAllReviewed(in: locale)
                    }
                    .accessibilityIdentifier("storePage.markAllReviewed")
                }
                SuggestionsMenuItems(
                    model: viewModel.suggestionBar(for: locale, assistant: assistants.assistantStatus.clientName),
                    filter: $viewModel.suggestionFilter,
                    showsOnlyFields: $viewModel.showsOnlySuggestedFields,
                    onDismissAll: { viewModel.dismissAllSuggestions(in: locale) },
                    onRestore: { viewModel.restoreDismissedSuggestions(in: locale) }
                )
            }
        } label: {
            Label("More", systemImage: "ellipsis")
                .labelStyle(.iconOnly)
        }
        .menuIndicator(.hidden)
        .fixedSize()
        .accessibilityIdentifier("storePage.more")
    }
}
