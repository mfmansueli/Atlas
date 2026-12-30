//
//  PaywallDoneView.swift
//  Atlas
//

import SwiftUI

/// After buying: what's unlocked, when the trial ends, and a button that
/// finishes what the person started.
struct PaywallDoneView: View {
    let model: PaywallModel
    let onClose: (_ continues: Bool) -> Void
    @Environment(AppSession.self) private var session: AppSession?
    /// The Sample App (README-DS §29); nil in previews.
    @Environment(SampleSession.self) private var sample: SampleSession?

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            Image(systemName: "checkmark.seal.fill")
                .font(.largeTitle.bold())
                .foregroundStyle(Palette.ok)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                Text(model.doneTitle)
                    .font(.title2.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("paywall.done.title")
                Text(model.doneSubtitle)
                    .font(.callout)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("paywall.done.subtitle")
            }
            Text("Unlocked")
                .font(.body.weight(.semibold))
                .padding(.top, Spacing.xSmall)
            VStack(alignment: .leading, spacing: Spacing.xSmall) {
                ForEach(ProFeature.allCases) { feature in
                    Label(feature.title, systemImage: "checkmark")
                        .font(.callout)
                }
            }
            Spacer(minLength: Spacing.small)
            HStack(spacing: Spacing.small) {
                Spacer()
                Button(openSample == nil ? model.closeTitle : SampleText.stay) { onClose(false) }
                    .keyboardShortcut(.cancelAction)
                    .accessibilityIdentifier("paywall.done.close")
                if let openSample {
                    leaveButton(openSample)
                } else if let title = model.continueTitle {
                    Button(title) { onClose(true) }
                        .buttonStyle(.borderedProminent)
                        .keyboardShortcut(.defaultAction)
                        .accessibilityIdentifier("paywall.done.continue")
                }
            }
            .controlSize(.large)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("paywall.done")
    }

    private var openSample: SampleSession? { sample?.isOpen == true ? sample : nil }

    /// Bought with the sample open: the plan is for their own apps.
    private func leaveButton(_ sample: SampleSession) -> some View {
        let back = sample.backTitle(account: session?.account)
        return Button(back ?? SampleText.connect) {
            onClose(false)
            if back == nil { SampleWindow.connect(sample) } else { SampleWindow.leave(sample) }
        }
        .buttonStyle(.borderedProminent)
        .keyboardShortcut(.defaultAction)
        .accessibilityIdentifier("paywall.done.leaveSample")
    }
}
