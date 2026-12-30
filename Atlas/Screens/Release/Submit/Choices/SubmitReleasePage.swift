//
//  SubmitReleasePage.swift
//  Atlas
//

import SwiftUI

/// "When Apple approves it": right away, by hand or on a date, and whether
/// it reaches a few people at a time. Nothing changes before Done.
struct SubmitReleasePage: View {
    @Bindable var model: SubmitSheetModel

    private var version: String { model.release.versionString }

    var body: some View {
        SubmitPage(
            title: String(localized: "When Apple approves it", comment: "kind:label · Submit sheet, how the version is released"),
            sentence: String(localized: "For \(version).", comment: "kind:description · Submit sheet, how the version is released, 1.4")
        ) {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(ReleaseTiming.Kind.allCases) { kind in
                    if kind != ReleaseTiming.Kind.allCases.first { Divider() }
                    SubmitChoiceRow(
                        title: title(kind), detail: detail(kind), isSelected: model.releaseOptions.timing == kind, identifier: "submit.timing.\(kind.rawValue)"
                    ) { model.releaseOptions.timing = kind }
                }
                if model.releaseOptions.timing == .scheduled { date }
                if model.release.status?.isFirstVersion == false { phased }
            }
        } buttons: {
            SubmitChoiceButtons(model: model, title: String(localized: "Done"), isEnabled: !isDatePast) { model.useRelease() }
        }
    }

    private var isDatePast: Bool {
        model.releaseOptions.timing == .scheduled && SubmissionOptions.onTheHour(model.releaseOptions.releaseDate) <= model.release.now()
    }

    private var date: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            DatePicker(
                String(localized: "Not before"), selection: $model.releaseOptions.releaseDate, in: model.release.now()...,
                displayedComponents: [.date, .hourAndMinute]
            )
            .atlasTextStyle(.body)
            .accessibilityIdentifier("submit.releaseDate")
            if isDatePast {
                InlineMessage.warning(String(localized: "Choose a later date.", comment: "kind:error · Submit sheet, a release date that has passed"))
                    .accessibilityIdentifier("submit.releaseDate.past")
            }
        }
        .padding(.leading, Metrics.questionRadioSize + Spacing.medium)
        .padding(.vertical, Spacing.small)
    }

    private var phased: some View {
        let title = String(localized: "A few people at a time", comment: "kind:label · Submit sheet, a phased release")
        let detail = String(
            localized: "Over 7 days, for people with automatic updates. You can pause it.", comment: "kind:description · Submit sheet, a phased release"
        )
        return Toggle(isOn: $model.releaseOptions.isPhased) {
            VStack(alignment: .leading, spacing: Spacing.tiny) {
                Text(title)
                    .atlasTextStyle(.headline)
                Text(detail)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .toggleStyle(.switch)
        .accessibilityLabel(Text(title))
        .accessibilityHint(Text(detail))
        .controlSize(.small)
        .padding(.top, Spacing.xLarge)
        .accessibilityIdentifier("submit.phased")
    }

    private func title(_ kind: ReleaseTiming.Kind) -> String {
        switch kind {
        case .afterApproval: String(localized: "Release \(version) right away", comment: "kind:label · Submit sheet, how the version is released, 1.4")
        case .manual, .scheduled: kind.title
        }
    }

    private func detail(_ kind: ReleaseTiming.Kind) -> String {
        switch kind {
        case .afterApproval:
            return String(localized: "People get it as soon as Apple approves it", comment: "kind:description · Submit sheet, how the version is released")
        case .manual:
            return String(localized: "Atlas tells you when it’s approved", comment: "kind:description · Submit sheet, how the version is released")
        case .scheduled:
            let day = SubmissionOptions.onTheHour(model.releaseOptions.releaseDate).formatted(.dateTime.month(.abbreviated).day().hour().minute())
            return String(localized: "Not before \(day), your time", comment: "kind:description · Submit sheet, how the version is released, Nov 24, 9:00")
        }
    }
}
