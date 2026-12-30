//
//  AppReviewPageView.swift
//  Atlas
//

import SwiftUI

/// App Review: who App Review contacts, the demo account when sign-in is
/// required, notes and files for the reviewer. They can change at any time, also
/// while Apple has the version and once it's on the App Store.
struct AppReviewPageView: View {
    @Bindable var viewModel: AppInformationViewModel
    @FocusState private var focusedField: AppInformationSuggestionField?

    var body: some View {
        if viewModel.isLoaded, let review = viewModel.review {
            VStack(alignment: .leading, spacing: Spacing.xLarge) {
                // Each field says only Apple sees it (board 88).
                AppInformationPageTools(whereShown: nil) {
                    Pill(
                        text: review.isComplete ? String(localized: "Complete") : String(localized: "Incomplete"),
                        style: review.isComplete ? .neutral : .warning
                    )
                    .fixedSize()
                    .accessibilityIdentifier("appInformation.review.status")
                    if let context = viewModel.versionContext {
                        AppInformationPlatformMenu(contexts: viewModel.versionContexts, selected: context) { platform in
                            Task { await viewModel.selectPlatform(platform) }
                        }
                    }
                }
                AppInformationSuggestionsPanel(viewModel: viewModel, page: .appReview)
                Group {
                    if !contactFields.isEmpty {
                        contactSection(review)
                    }
                    if viewModel.showsField(.demoAccountRequired) || viewModel.showsField(.demoAccountName) {
                        signInSection(review)
                    }
                    if viewModel.showsField(.notes) {
                        notesSection(review)
                    }
                    if viewModel.showsReviewerFiles {
                        ReviewerFilesSection(viewModel: viewModel)
                    }
                }
                .disabled(!viewModel.isReviewEditable)
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("appInformation.appReview")
            .onChange(of: viewModel.focusRequest, initial: true) {
                guard let field = viewModel.focusRequest, field.page == .appReview else { return }
                focusedField = field
                viewModel.focusRequest = nil
            }
        }
    }

    /// The contact rows "Only fields with suggestions or changes" leaves.
    private var contactFields: [AppReviewField] {
        [AppReviewField.firstName, .lastName, .phone, .email].filter { field in
            AppInformationSuggestionField(reviewField: field).map(viewModel.showsField) ?? true
        }
    }

    private func contactSection(_ review: AppReviewValues) -> some View {
        AppInformationFormSection(title: String(localized: "Contact")) {
            ForEach(Array(contactFields.enumerated()), id: \.element) { index, field in
                if index > 0 { Divider() }
                textRow(field, review)
                // While the phone is being typed it isn't wrong yet.
                if let problem = field.problem(in: review.text(field)), focusedField != AppInformationSuggestionField(reviewField: field) {
                    Text(problem)
                        .atlasTextStyle(.subheadline)
                        .foregroundStyle(Palette.err)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, Spacing.medium + 2)
                        .padding(.bottom, Spacing.small)
                        .accessibilityIdentifier("appInformation.review.\(field.rawValue).problem")
                }
                if let suggestionField = AppInformationSuggestionField(reviewField: field) {
                    AppInformationFieldSuggestions(viewModel: viewModel, field: suggestionField)
                }
            }
        }
    }

    private func signInSection(_ review: AppReviewValues) -> some View {
        AppInformationFormSection(title: String(localized: "Sign-in")) {
            AppInformationFormRow(
                label: AppReviewField.signInRequired.title,
                detail: String(localized: "App Review needs a demo account to get past it"),
                whereShown: AppInformationFieldPlacement.onlyApple
            ) {
                Toggle(AppReviewField.signInRequired.title, isOn: Binding(get: { review.signInRequired }, set: { viewModel.setSignInRequired($0) }))
                    .toggleStyle(.switch)
                    .labelsHidden()
                    .accessibilityIdentifier("appInformation.review.signInRequired")
            }
            AppInformationFieldSuggestions(viewModel: viewModel, field: .demoAccountRequired)
            // A suggested user name shows even before sign-in is required.
            if review.signInRequired || viewModel.shownSuggestion(.demoAccountName) != nil {
                Divider()
                textRow(.userName, review)
                AppInformationFieldSuggestions(viewModel: viewModel, field: .demoAccountName)
            }
            if review.signInRequired {
                Divider()
                AppInformationFormRow(label: AppReviewField.password.title, whereShown: AppInformationFieldPlacement.onlyApple) {
                    PasswordField(title: AppReviewField.password.title, text: review.password, isVisible: $viewModel.isPasswordVisible) {
                        viewModel.setReviewText($0, for: .password)
                    }
                }
            }
        }
    }

    private func notesSection(_ review: AppReviewValues) -> some View {
        let limit = AppReviewField.notesLimit
        let count = limit.count(review.notes)
        let problem = AppReviewField.notes.problem(in: review.notes)
        let isOver = problem != nil
        return VStack(alignment: .leading, spacing: Spacing.xSmall) {
            HStack {
                Text(AppReviewField.notes.title.uppercased())
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Palette.label2)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Text("\(count.formatted()) / \(limit.maximum.formatted())")
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(isOver ? Palette.err : Palette.label2)
                    .help(Text("Bytes: an accented letter counts as 2.", comment: "kind:tooltip · the notes’ counter"))
                    .accessibilityLabel(Text("\(count) of \(limit.maximum) bytes", comment: "kind:accessibility · the notes’ counter"))
                    .accessibilityIdentifier("appInformation.review.notesCount")
            }
            Text(AppInformationFieldPlacement.onlyApple)
                .atlasTextStyle(.subheadline)
                .foregroundStyle(Palette.label2)
            TextEditor(text: Binding(get: { review.notes }, set: { viewModel.setReviewText($0, for: .notes) }))
                .font(.body)
                .scrollContentBackground(.hidden)
                .padding(Spacing.xSmall)
                .frame(minHeight: 96)
                .background(Palette.content, in: RoundedRectangle(cornerRadius: Radius.field, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: Radius.field, style: .continuous)
                        .strokeBorder(isOver ? Palette.errMark : Palette.separator2, lineWidth: isOver ? 1.5 : 0.5)
                }
                .focused($focusedField, equals: .notes)
                .accessibilityLabel(Text(AppReviewField.notes.title))
                .accessibilityIdentifier("appInformation.review.notes")
            if let problem {
                Text(problem)
                    .atlasTextStyle(.subheadline)
                    .foregroundStyle(Palette.err)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("appInformation.review.notesProblem")
            }
            AppInformationFieldSuggestions(viewModel: viewModel, field: .notes)
                .padding(.horizontal, -(Spacing.medium + 2))
        }
    }

    private func textRow(_ field: AppReviewField, _ review: AppReviewValues) -> some View {
        AppInformationFormRow(
            label: field.title,
            detail: field == .phone ? String(localized: "With + and the country code", comment: "kind:hint · App Review contact’s phone") : nil,
            whereShown: AppInformationFieldPlacement.onlyApple
        ) {
            TextField(field.title, text: Binding(get: { review.text(field) }, set: { viewModel.setReviewText($0, for: field) }))
                .labelsHidden()
                .textContentType(field == .userName ? .username : nil)
                // Narrower in the smallest window, so the row fits.
                .frame(minWidth: 160, maxWidth: 260)
                .focused($focusedField, equals: AppInformationSuggestionField(reviewField: field))
                .accessibilityIdentifier("appInformation.review.\(field.rawValue)")
        }
    }
}
