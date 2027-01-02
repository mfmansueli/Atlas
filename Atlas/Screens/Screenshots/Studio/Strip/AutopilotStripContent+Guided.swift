//
//  AutopilotStripContent+Guided.swift
//  Atlas
//

import Foundation

/// The strip for the guided Autopilot: Start… (or Continue Setup…) with
/// what it makes in three steps, the run's progress while it goes on its
/// own, "Your turn" at the two stops, and Approved once Approve All put it
/// in Review & Push (Sent for a run pushed from the sheet before board 57).
extension AutopilotStripContent {
    /// - Parameters:
    ///   - assistant: The connected assistant that can run Xcode, if any.
    ///   - hasNewSet: Renders wait in Review & Push.
    ///   - stall: Why nobody works on the run although it has work left.
    static func guided(
        run: AutopilotRun?,
        appName: String,
        assistant: String?,
        designProject: DesignProject?,
        hasNewSet: Bool,
        stall: AutopilotStall? = nil,
        now: Date = .now,
        family: AppScreenshotFamily = .iOS
    ) -> AutopilotStripContent {
        let stage = run?.stage
        if assistant == nil, stage == nil || stage == .plan || (stage == .ready && run?.guidedReview?.isFinished == true) {
            return make(run: run, appName: appName, assistant: assistant, designProject: designProject, hasNewSet: hasNewSet, family: family)
        }
        guard let run, let stage else { return start(isSetUp: false, family: family) }
        switch stage {
        case .plan:
            return start(isSetUp: true, family: family)
        case .waiting, .capture, .design, .localize:
            return running(run, stall: stall, now: now)
        case .pick:
            return yourTurn(
                text: String(localized: "Pick the captures: every screen has its tries ready."),
                title: String(localized: "Pick the Captures…")
            )
        case .choose:
            return yourTurn(
                text: chooseText(run),
                title: String(localized: "Choose the Look…")
            )
        case .watchPreview:
            if let loop = AutopilotLoopProgress.make(run, now: now) { return makingLoop(loop) }
            return yourTurn(text: reviewText, title: String(localized: "Review…"))
        case .ready:
            return ready(run)
        }
    }

    /// Ready: Review… until Approve All; then approved, waiting in Review
    /// & Push; or, for a run pushed from the sheet before board 57, sent.
    private static func ready(_ run: AutopilotRun) -> AutopilotStripContent {
        guard run.guidedReview?.isFinished == true else {
            // A set the person doesn't want to push can be dropped for a
            // new run (the captures stay to reuse); Review was the only way
            // out before.
            var review = yourTurn(text: reviewText, title: String(localized: "Review…"))
            review.secondary = .runAutopilot
            review.secondaryTitle = String(localized: "New Run…")
            return review
        }
        let pushed = run.guidedReview?.pushedAt != nil
        return AutopilotStripContent(
            kind: .ready,
            title: pushed ? String(localized: "Sent to the App Store") : String(localized: "Approved"),
            pill: pushed ? String(localized: "Pushed") : String(localized: "In Review & Push"),
            pillStyle: .decrease,
            text: pushed
                ? String(
                    localized: "Apple is processing the new files; the App Store page changes within minutes.",
                    comment: "kind:description · Autopilot, after a push"
                )
                : String(localized: "All approved. Push it from Review & Push."),
            primary: .runAutopilot,
            primaryTitle: String(localized: "New Run…"),
            secondary: .open
        )
    }

    private static let reviewText = String(localized: "Made and checked. Review, then approve.")

    /// "Choose the look: the screenshot looks and headers are ready."
    private static func chooseText(_ run: AutopilotRun) -> String {
        switch (run.choosesDirection, run.usesConcepts) {
        case (true, true):
            String(localized: "Choose the look: the screenshot looks and headers are ready.")
        case (false, true):
            String(localized: "Choose the look: the headers are ready.")
        case _ where run.plan.makesScreenshots:
            String(localized: "Choose the look: the screenshot looks are ready.")
        default:
            String(localized: "Choose the look: the App Preview’s looks are ready.")
        }
    }

    /// What a run makes: only screenshots where the app isn't on iPhone or
    /// iPad, and no look to choose on Apple Watch.
    private static func startText(_ family: AppScreenshotFamily) -> String {
        switch family {
        case .iOS:
            String(localized: """
            New screenshots, App Preview and header artwork in 3 steps. You choose the look and review; Autopilot does the rest.
            """)
        case .mac, .vision:
            String(
                localized: "New screenshots in 3 steps. You choose the look and review; Autopilot does the rest.",
                comment: "kind:description · the Autopilot strip of an app only for Mac or Apple Vision Pro"
            )
        case .watch:
            String(
                localized: "New screenshots in 3 steps. You review; Autopilot does the rest.",
                comment: "kind:description · the Autopilot strip of an app only for Apple Watch"
            )
        }
    }

    private static func start(isSetUp: Bool, family: AppScreenshotFamily) -> AutopilotStripContent {
        AutopilotStripContent(
            kind: .idle,
            title: String(localized: "Autopilot"),
            pill: isSetUp ? nil : String(localized: "New"),
            pillStyle: .accent,
            text: startText(family),
            primary: isSetUp ? .open : .runAutopilot,
            primaryTitle: isSetUp ? String(localized: "Continue Setup…") : String(localized: "Start…")
        )
    }

    /// "Designing in Northpier Brand · 40%. You’ll be notified when it
    /// needs you."
    /// Paused (Atlas was closed) or stopped, it says so instead:
    /// MB Admin's strip said "Autopilot is running" while nothing ran.
    private static func running(_ run: AutopilotRun, stall: AutopilotStall?, now: Date) -> AutopilotStripContent {
        let progress = GuidedRunProgress.make(run, now: now)
        let percent = Int((progress.fraction * 100).rounded())
        let problems = run.problemGroups.count
        var content = AutopilotStripContent(
            kind: .running,
            title: String(localized: "Autopilot is running"),
            pill: problems == 0 ? nil : problems == 1 ? String(localized: "1 problem") : String(localized: "\(problems) problems"),
            pillStyle: .danger,
            text: String(localized: "\(progress.title) · \(percent)%. You’ll be notified when it needs you."),
            progress: min(max(progress.fraction, 0.02), 1),
            primary: .open
        )
        switch stall {
        case .notRunning:
            content.title = String(localized: "Autopilot is paused")
        case .ended:
            content.title = String(localized: "Autopilot stopped")
        case .quiet, .handedBack, nil:
            // Alba's run, no simulator booting on the Mac, said "Autopilot
            // is running… You’ll be notified when it needs you" with all
            // 294 captures waiting on the person.
            if run.waitsOnlyOnProblems {
                content.title = String(localized: "Autopilot is waiting for you")
                content.text = problems == 1
                    ? String(localized: "\(progress.line). Nothing else can go on: open it to retry the problem or leave its part out.")
                    : String(localized: "\(progress.line). Nothing else can go on: open it to retry the \(problems) problems or leave their parts out.")
            }
            return content
        }
        content.text = stall?.headline(of: run, now: now) ?? content.text
        content.primaryTitle = String(localized: "Continue…")
        return content
    }

    /// The new header loop on its way: not the person's turn yet, though
    /// the run is at Review.
    private static func makingLoop(_ loop: AutopilotLoopProgress) -> AutopilotStripContent {
        AutopilotStripContent(
            kind: .running,
            title: String(localized: "Autopilot is running"),
            text: loop.line.isEmpty ? loop.title : "\(loop.title) · \(loop.line)",
            progress: loop.fraction.map { min(max($0, 0.02), 1) },
            primary: .open
        )
    }

    private static func yourTurn(text: String, title: String) -> AutopilotStripContent {
        AutopilotStripContent(
            kind: .yourTurn,
            title: String(localized: "Autopilot needs you"),
            pill: String(localized: "Your turn"),
            pillStyle: .machineTranslated,
            text: text,
            primary: .open,
            primaryTitle: title
        )
    }
}
