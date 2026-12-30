//
//  NewVersionSheet.swift
//  Atlas
//

import SwiftUI

/// "New Version": the number (the latest plus one to start with) and, for
/// an app on several platforms, which one. Add to Review & Push queues it;
/// App Store Connect creates it when the person pushes. "Change Number" is
/// the same question about the version that's already being written.
struct NewVersionSheet: View {
    enum Purpose {
        case newVersion
        case changeNumber
    }

    let viewModel: StorePageViewModel
    let purpose: Purpose

    @State private var draft: NewAppVersion
    @Environment(\.dismiss) private var dismiss

    init(viewModel: StorePageViewModel, purpose: Purpose = .newVersion) {
        self.viewModel = viewModel
        self.purpose = purpose
        _draft = State(initialValue: purpose == .newVersion ? viewModel.newVersionStart : viewModel.nextNumberStart)
    }

    private var problem: NewAppVersionProblem? { viewModel.newVersionProblem(draft) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                Text(title)
                    .font(.title2.weight(.semibold))
                Text(explanation)
                    .font(.callout)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding([.horizontal, .top], Spacing.xLarge)
            .padding(.bottom, Spacing.medium)
            form
                .padding(.horizontal, Spacing.xLarge)
                .padding(.bottom, Spacing.large)
            Divider()
            HStack(spacing: Spacing.small) {
                Button("Cancel", role: .cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                    .accessibilityIdentifier("storePage.newVersion.cancel")
                Spacer()
                Button(actionTitle, action: act)
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
                    .disabled(problem != nil)
                    .accessibilityIdentifier("storePage.newVersion.add")
            }
            .buttonBorderShape(.capsule)
            .padding(Spacing.large)
        }
        .frame(width: 480)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("storePage.newVersion")
    }

    private var title: String {
        switch purpose {
        case .newVersion: String(localized: "New Version")
        case .changeNumber: String(localized: "Change Number", comment: "kind:title · Store Page, the next version’s number")
        }
    }

    private var explanation: String {
        switch purpose {
        case .newVersion: String(localized: "Created in Prepare for Submission when you push. Then edit its texts here.")
        case .changeNumber:
            String(localized: "What you wrote stays. App Store Connect gets the number when you push.", comment: "kind:description · Change Number sheet")
        }
    }

    private var actionTitle: String {
        switch purpose {
        case .newVersion: String(localized: "Add to Review & Push")
        case .changeNumber: String(localized: "Change", comment: "kind:button · Change Number sheet")
        }
    }

    private func act() {
        switch purpose {
        case .newVersion: viewModel.queueNewVersion(draft)
        case .changeNumber:
            if viewModel.changeNextNumber(to: draft.versionString) == nil { dismiss() }
        }
    }

    private var form: some View {
        Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: Spacing.medium, verticalSpacing: Spacing.small) {
            if purpose == .newVersion, viewModel.newVersionPlatforms.count > 1 {
                GridRow {
                    Text("Platform")
                        .gridColumnAlignment(.trailing)
                    Picker("Platform", selection: platform) {
                        ForEach(viewModel.newVersionPlatforms, id: \.self) { platform in
                            Text(StorePageVersion.title(ofPlatform: platform) ?? platform).tag(platform)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.segmented)
                    .fixedSize()
                    .accessibilityIdentifier("storePage.newVersion.platform")
                }
            }
            GridRow {
                Text("Version")
                    .gridColumnAlignment(.trailing)
                VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                    TextField("1.0", text: $draft.versionString)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 120)
                        .accessibilityLabel(Text("Version number"))
                        .accessibilityIdentifier("storePage.newVersion.number")
                    note
                }
            }
        }
    }

    @ViewBuilder
    private var note: some View {
        if let problem {
            InlineMessage.warning(problem.message)
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("storePage.newVersion.problem")
        } else if let latest = viewModel.latestVersion(on: draft.platform) {
            Group {
                if latest.state.isLive {
                    Text("The latest is \(latest.versionString), on the App Store.", comment: "kind:description · New Version sheet")
                } else {
                    Text("The latest is \(latest.versionString), \(latest.state.title).")
                }
            }
            .font(.subheadline)
            .foregroundStyle(Palette.label2)
            .accessibilityIdentifier("storePage.newVersion.latest")
        }
    }

    /// Picking another platform starts its number from its own latest.
    private var platform: Binding<String> {
        Binding {
            draft.platform
        } set: { platform in
            guard platform != draft.platform else { return }
            draft = NewAppVersion(versionString: viewModel.suggestedNewVersionNumber(on: platform), platform: platform)
        }
    }
}
