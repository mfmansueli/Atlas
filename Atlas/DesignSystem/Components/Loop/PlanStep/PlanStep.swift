//
//  PlanStep.swift
//  Atlas
//

import SwiftUI

/// One step of a grow plan (README-DS §18.5, board 99): a NextUpItem with
/// a numbered ai lead and, under the why, “Expected: … · check on {date}”
/// beside `chart.line.uptrend.xyaxis`. Running sweeps the step's title
/// (§7 Working, the one loop); accepting turns the lead neutral with a
/// check and dismissing dims the step, both in the motion tokens, and
/// Reduce Motion swaps them directly. Accepting adds the step to Next up;
/// nothing is sent. The action slot holds Accept, or Undo once dismissed.
struct PlanStep<Action: View>: View {
    let number: Int
    let title: String
    var why: String?
    /// “Expected: about 1 in 10 start a trial · check on 20 Dec”.
    var expected: String?
    var state: PlanStepState = .suggested
    @ViewBuilder let action: () -> Action
    /// Beside the title: how sure the assistant is and the step's state in
    /// words (“In Xcode”, “Not pushed”, “Done”). Under the why: the gloss
    /// (“Means: …”) and a note with its symbol (“Fix on branch atlas/free-week
    /// · waiting for a build”). Set with `details(…)`.
    private var confidence: HowSure?
    private var pill: Pill?
    private var gloss: String?
    private var note: String?
    private var noteSystemImage = "info.circle"

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(
        number: Int,
        title: String,
        why: String? = nil,
        expected: String? = nil,
        state: PlanStepState = .suggested,
        @ViewBuilder action: @escaping () -> Action
    ) {
        self.number = number
        self.title = title
        self.why = why
        self.expected = expected
        self.state = state
        self.action = action
    }

    var body: some View {
        NextUpItem(lead: lead, title: title, why: why) {
            if let confidence, !state.showsCheck, !state.isDimmed {
                HowSureLabel(confidence: confidence)
            }
            if let pill { pill }
        } below: {
            if let gloss {
                GlossLine(gloss: gloss)
            }
            if let expected {
                Label {
                    Text(expected)
                        .fixedSize(horizontal: false, vertical: true)
                } icon: {
                    Image(systemName: "chart.line.uptrend.xyaxis")
                }
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
            }
            if let note {
                Label {
                    Text(note)
                        .fixedSize(horizontal: false, vertical: true)
                } icon: {
                    Image(systemName: noteSystemImage)
                }
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
            }
        } action: {
            action()
        }
        .environment(\.nextUpTitleSweeps, state == .running)
        .opacity(state.isDimmed ? Metrics.loopDimmedOpacity : 1)
        .animation(reduceMotion ? MotionTiming.fast.animation : MotionTiming.base.animation, value: state)
        .accessibilityLabel(Text(verbatim: [title, why].compactMap(\.self).joined(separator: ". ")))
        .accessibilityValue(Text(stateWord))
    }

    /// The step's how-sure, state pill, gloss and note (all optional).
    func details(
        confidence: HowSure? = nil, pill: Pill? = nil, gloss: String? = nil, note: String? = nil, noteSystemImage: String = "info.circle"
    ) -> Self {
        var step = self
        step.confidence = confidence
        step.pill = pill
        step.gloss = gloss
        step.note = note
        step.noteSystemImage = noteSystemImage
        return step
    }

    private var lead: NextUpLead {
        state.showsCheck
            ? NextUpLead(tone: state.leadTone, systemImage: "checkmark")
            : NextUpLead(tone: state.leadTone, number: number)
    }

    /// What VoiceOver adds after the step's words.
    private var stateWord: String {
        switch state {
        case .suggested: String(localized: "Suggested", comment: "kind:accessibility-label")
        case .running: String(localized: "Writing", comment: "kind:accessibility-label")
        case .accepted: String(localized: "Accepted", comment: "kind:accessibility-label")
        case .dismissed: String(localized: "Dismissed", comment: "kind:accessibility-label")
        case .done: String(localized: "Done", comment: "kind:accessibility-label")
        }
    }
}

#Preview {
    VStack(spacing: 0) {
        PlanStep(
            number: 1, title: "Show the free week in onboarding", why: "0 of 24 downloads started a trial; onboarding never shows Premium.",
            expected: "Expected: about 1 in 10 start a trial · check on 20 Dec"
        ) {
            Button("Accept") {}.rowActionButton()
        }
        Divider()
        PlanStep(number: 2, title: "Unblock 1.2.2", state: .accepted) { EmptyView() }
        Divider()
        PlanStep(number: 3, title: "Answer the 2 reviews", state: .dismissed) {
            Button("Undo") {}.plainButton()
        }
    }
    .padding()
    .frame(width: 600)
}
