//
//  EditorFieldRow.swift
//  Atlas
//

import SwiftUI

/// One of the next version's fields, as a card: its title and where it
/// appears on the App Store, tags and counter, the text, the inline error,
/// what App Review would reject in it, for keywords the token view, where
/// its value came from, what the App Store says when that's different, then
/// the field's suggestion (its purple edge goes round the card).
struct EditorFieldRow: View {
    let viewModel: StorePageViewModel
    let field: ListingField
    let locale: StoreLocale

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            titleLine
            if viewModel.canEdit(field, in: locale) {
                EditorFieldInput(
                    field: field,
                    locale: locale,
                    text: binding,
                    isEditable: true,
                    isBlocked: validation.isBlocking,
                    isFocusRequested: viewModel.focusRequest == ListingFieldKey(locale, field)
                ) {
                    viewModel.focusRequest = nil
                }
            } else {
                locked
            }
            EditorFieldProblems(viewModel: viewModel, field: field, locale: locale)
            if field == .keywords, !viewModel.value(.keywords, in: locale).isEmpty {
                KeywordTokensView(
                    analysis: viewModel.keywordAnalysis(in: locale),
                    isEditable: viewModel.canEdit(.keywords, in: locale),
                    onRemove: { viewModel.removeKeyword(at: $0, in: locale) },
                    onOptimize: { viewModel.optimizeKeywords(in: locale) }
                )
            }
            if let provenance = viewModel.provenance(field, in: locale) {
                // One Undo: the App Store line's opens the suggestion again too.
                SuggestionProvenanceLine(
                    provenance: provenance, currentValue: viewModel.value(field, in: locale),
                    onUndo: liveText == nil ? { viewModel.undoSuggestion(field, in: locale) } : nil
                )
            }
            if let liveText {
                StorePageLiveTextLine(
                    label: liveTextLabel, text: liveText, isRightToLeft: locale.isRTL && !field.isURL,
                    actionTitle: String(localized: "Undo", comment: "kind:button"), fieldTitle: field.title, identifier: field.rawValue
                ) {
                    viewModel.undoChange(field, in: locale)
                }
            }
            if let suggestion {
                FieldSuggestionCard(
                    fieldTitle: field.title,
                    suggestion: suggestion,
                    current: viewModel.value(field, in: locale),
                    suggested: suggestion.value,
                    meta: viewModel.suggestionMeta(suggestion),
                    isRightToLeft: locale.isRTL,
                    onUseNaturalVersion: { viewModel.useNaturalVersion(suggestion) },
                    onUndoNaturalVersion: { viewModel.undoNaturalVersion(suggestion) },
                    onDismiss: { viewModel.dismissSuggestion(suggestion) },
                    onUseAndEdit: { viewModel.useAndEditSuggestion(suggestion) },
                    onAccept: { viewModel.acceptSuggestion(suggestion) }
                )
            } else if viewModel.isComing(field, in: locale), let run = viewModel.suggestionRun {
                SuggestionComingPlaceholder(client: run.client)
            }
        }
        .padding(.horizontal, Spacing.medium)
        .padding(.vertical, 10)
        .background(Palette.raised, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .cardOutline(hasSuggestion: suggestion != nil)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("storePage.field.\(field.rawValue)")
    }

    private var suggestion: FieldSuggestion? { viewModel.shownSuggestion(field, in: locale) }
    private var draft: ListingFieldDraft { viewModel.draft(field, in: locale) }
    private var validation: ListingFieldValidation { viewModel.validation(of: field, in: locale) }

    /// What the App Store says, while this version says something else and
    /// it can still be put back.
    private var liveText: String? {
        guard viewModel.canEdit(field, in: locale), viewModel.differsFromLive(field, in: locale) else { return nil }
        return viewModel.liveText(field, in: locale)
    }

    /// What's New is new in every version, so its line names the last one's.
    private var liveTextLabel: String {
        guard field == .whatsNew, let number = viewModel.context?.liveNumber else {
            return String(localized: "On the App Store:", comment: "kind:caption · Store Page, before the text people see now")
        }
        return String(localized: "In \(number):", comment: "kind:caption · Store Page, before the last version’s What’s New")
    }

    /// The version can change and this can't: the app's own texts, while
    /// App Store Connect has them locked. No field, so it doesn't look like
    /// one.
    private var locked: some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            let value = viewModel.value(field, in: locale)
            Group {
                if value.isEmpty {
                    Text("Not filled in", comment: "kind:status · Store Page, a text to read that’s empty")
                        .foregroundStyle(Palette.label3)
                } else {
                    Text(verbatim: value)
                }
            }
            .atlasTextStyle(.body)
            .textSelection(.enabled)
            .fixedSize(horizontal: false, vertical: true)
            Text("App Store Connect has this one locked for now.", comment: "kind:description · Store Page, under a text that can’t change while others can")
                .atlasTextStyle(.subheadline)
                .foregroundStyle(Palette.label2)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("storePage.locked.\(field.rawValue)")
    }

    private var binding: Binding<String> {
        Binding {
            viewModel.value(field, in: locale)
        } set: { value in
            viewModel.edit(field, in: locale, to: value)
        }
    }

    private var titleLine: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
            Text(field.title)
                .font(.subheadline.weight(.semibold))
                .fixedSize()
            Text(field.whereShown(version: viewModel.content?.version.versionString))
                .font(.footnote)
                .foregroundStyle(Palette.label2)
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(maxWidth: .infinity, alignment: .leading)
            if field == .keywords, viewModel.tab == .next {
                CheckWordsButton(viewModel: viewModel, locale: locale)
            }
            if draft.isMachineTranslated {
                Pill(text: String(localized: "Machine-translated"), systemImage: "sparkle", style: .machineTranslated)
                    .fixedSize()
                    .accessibilityLabel(Text("Machine-translated, not reviewed"))
                Button("Mark Reviewed") {
                    viewModel.markReviewed(field, in: locale)
                }
                .buttonStyle(.link)
                .font(.subheadline)
                .fixedSize()
                .accessibilityIdentifier("storePage.markReviewed.\(field.rawValue)")
            }
            if let client = draft.proposedBy {
                SourceTag(source: .assistant(client: client))
                    .fixedSize()
            } else if let source = draft.suggestionSource {
                SourceTag(source: source)
                    .fixedSize()
            }
            if draft.isPending {
                HStack(spacing: Spacing.xxSmall) {
                    UnsavedDot(size: 6)
                    Text("Not pushed")
                }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Palette.accentText)
                .padding(.horizontal, 6)
                .padding(.vertical, 1)
                .background(Palette.accentTint, in: Capsule())
                .fixedSize()
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text("Not pushed"))
                .accessibilityIdentifier("storePage.notPushed.\(field.rawValue)")
            }
            EditorFieldCounter(field: field, value: viewModel.value(field, in: locale))
        }
    }
}
