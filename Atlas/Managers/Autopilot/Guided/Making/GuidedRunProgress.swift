//
//  GuidedRunProgress.swift
//  Atlas
//

import Foundation

/// Making it's one bar and one sentence: "Capturing in Simulator", "5 of
/// 10 captures · about 6 min left". Times are estimates: from how fast the
/// run has gone so far once something has arrived, else from the plan.
struct GuidedRunProgress: Hashable, Sendable {
    var title: String
    /// 0–1.
    var fraction: Double
    var line: String
    /// About how many minutes until the next part is done; nil when
    /// nothing is left to wait for.
    var minutesLeft: Int?
    /// Whether `fraction` counts finished steps; false while starting or
    /// picking the screens, when the bar only shows it began. The toolbar's
    /// Autopilot button draws its bar only for counted progress.
    var isCounted = true

    static func make(_ run: AutopilotRun, now: Date) -> GuidedRunProgress {
        var progress = stageProgress(run, now: now)
        // A capture-only run says what it redoes.
        if run.isRecapturing, let title = run.recaptureTitle, [.waiting, .capture, .localize].contains(run.stage) {
            progress.title = title
        }
        return progress
    }

    private static func stageProgress(_ run: AutopilotRun, now: Date) -> GuidedRunProgress {
        switch run.stage {
        case .plan, .waiting:
            waiting(run)
        case .capture:
            capture(run, now: now)
        case .pick:
            GuidedRunProgress(
                title: String(localized: "Pick the captures"), fraction: 1,
                line: String(localized: "Captured. \(run.client ?? String(localized: "The assistant"))’s picks are already selected.")
            )
        case .design:
            design(run)
        case .choose:
            GuidedRunProgress(title: String(localized: "Choose the look"), fraction: 1, line: "")
        case .localize:
            localize(run, now: now)
        case .watchPreview, .ready:
            GuidedRunProgress(title: String(localized: "Made and checked"), fraction: 1, line: "")
        }
    }

    /// Before anything arrives the plan says how long capturing and
    /// recording take: MB Admin's run said "Next for you: choose the look,
    /// in about 4 min" with about 14 min of capturing still to come.
    private static func waiting(_ run: AutopilotRun) -> GuidedRunProgress {
        let client = run.client ?? String(localized: "Claude Code")
        let kept = run.capturesKeptAtStart
        let capturing = run.plan.makesScreenshots || !run.plan.artworkTargets.isEmpty
            ? AutopilotEstimate.captureMinutes(for: run.plan, kept: kept) : 0
        let left = capturing + AutopilotEstimate.recordingMinutes(for: run.plan)
        return GuidedRunProgress(
            title: String(localized: "Starting \(client)"), fraction: 0.02,
            line: (run.plan.capturesOnlyOnMac
                ? String(localized: "\(client) opens the project", comment: "kind:description · a run that captures only a Mac app is starting")
                : String(localized: "\(client) opens the project, starts Simulator")) + aboutLeft(left),
            minutesLeft: left > 0 ? left : nil, isCounted: false
        )
    }

    private static func capture(_ run: AutopilotRun, now: Date) -> GuidedRunProgress {
        let total = run.totalCaptures
        // The assistant reads the project and picks the screens first:
        // MB Admin's run said "Recording in Simulator · 0 of 2 recordings"
        // while it did.
        if run.plan.awaitsScreens { return choosingScreens(run) }
        // A run that only records for its App Preview, or whose captures
        // are all in and only its recordings are left.
        guard total > 0, run.capturedCount < total || run.remainingRecordings.isEmpty else { return recording(run) }
        let done = run.capturedCount
        if run.waitsOnlyOnProblems {
            let waiting = total - done
            let line = waiting == 1
                ? String(localized: "\(done) of \(total) captures · 1 needs you")
                : String(localized: "\(done) of \(total) captures · \(waiting) need you")
            return GuidedRunProgress(title: capturingTitle(run.plan), fraction: fraction(done, total), line: line)
        }
        // The pace from this start's first capture (building the app and
        // picking the screens come before it), with pauses cut short. The
        // captures kept from the last run arrived before it: Bruma's run,
        // reusing 54 of 432, said "about 4 h 9 min left" before its first
        // new one, the old run's hours and its pause counted as this one's.
        let fresh = run.captures.filter { $0.receivedAt >= run.startedAt ?? .distantPast && run.plan.fits($0) }
        let freshDone = min(done, Set(fresh.map(\.target)).count)
        let since = activeStart(of: fresh.map(\.receivedAt).sorted(), now: now)
        // Captures being taken again count too: Alba's run said "290 of 294
        // captures · about 3 min left" with 14 to take again.
        let again = capturedAgain(run)
        let left = (minutesLeft(done: freshDone, total: freshDone + total - done + again, since: since, now: now)
            ?? AutopilotEstimate.captureMinutes(for: total - done + again)) + recordingMinutesLeft(run)
        let count = again > 0
            ? String(localized: "\(done) of \(total) captures · \(again) again")
            : String(localized: "\(done) of \(total) captures")
        let line = count + aboutLeft(left)
        return GuidedRunProgress(title: capturingTitle(run.plan), fraction: fraction(done, total), line: line, minutesLeft: left)
    }

    /// A Mac app runs on this Mac, with no simulator.
    private static func capturingTitle(_ plan: AutopilotPlan) -> String {
        plan.capturesOnlyOnMac
            ? String(localized: "Capturing on this Mac", comment: "kind:title · a run that captures only a Mac app")
            : String(localized: "Capturing in Simulator")
    }

    /// Screens already captured that the person asked to retry.
    static func capturedAgain(_ run: AutopilotRun) -> Int {
        Set(run.retries.map(\.target).filter(run.hasCapture(for:))).count
    }

    private static func recording(_ run: AutopilotRun) -> GuidedRunProgress {
        let recordings = run.plan.recordingTargets.count
        let done = max(0, recordings - run.remainingRecordings.count)
        let left = max(1, recordingMinutesLeft(run))
        return GuidedRunProgress(
            title: String(localized: "Recording the App Preview"), fraction: fraction(done, recordings),
            line: String(localized: "\(done) of \(recordings) recordings") + aboutLeft(left), minutesLeft: left
        )
    }

    private static func choosingScreens(_ run: AutopilotRun) -> GuidedRunProgress {
        let client = run.client ?? String(localized: "Claude Code")
        let left = AutopilotEstimate.captureMinutes(for: run.plan) + recordingMinutesLeft(run)
        return GuidedRunProgress(
            title: String(localized: "Picking the screens"), fraction: 0.04,
            line: String(localized: "\(client) picks the app’s best screens") + aboutLeft(left),
            minutesLeft: left, isCounted: false
        )
    }

    private static func design(_ run: AutopilotRun) -> GuidedRunProgress {
        let directions = run.expectedDirections
        let concepts = run.expectedConcepts
        let madeDirections = min(run.directions.count, directions)
        let madeConcepts = min(run.designedConcepts.count, concepts)
        var parts: [String] = []
        if directions > 0 {
            parts.append(run.plan.makesScreenshots
                ? String(localized: "\(madeDirections) of \(directions) screenshot looks")
                : String(localized: "\(madeDirections) of \(directions) looks"))
        }
        if concepts > 0 { parts.append(String(localized: "\(madeConcepts) of \(concepts) headers")) }
        let total = directions + concepts
        let done = madeDirections + madeConcepts
        let full = AutopilotEstimate.designMinutes(for: run.designKind) + AutopilotEstimate.extrasDesignMinutes(for: run.plan)
        let left = share(of: full, left: total - done, total: total)
        let title = if let brand = run.designName, run.designKind.usesDesignAI {
            String(localized: "Designing in \(brand)")
        } else {
            String(localized: "Designing")
        }
        let line = (parts.isEmpty ? String(localized: "Designing") : parts.joined(separator: " · ")) + aboutLeft(left)
        return GuidedRunProgress(title: title, fraction: fraction(done, total), line: line, minutesLeft: left)
    }

    private static func localize(_ run: AutopilotRun, now: Date) -> GuidedRunProgress {
        let plan = run.plan
        let total = plan.localeCodes.count
        let checking = Double(GuidedMakeSummary.checkMinutes(plan))
        let making = AutopilotEstimate.artworkMinutes(for: plan) + AutopilotEstimate.previewsMinutes(for: plan)
        // The share of the bar checking the languages takes.
        let checkShare = checking / max(checking + making, 1)
        // Then the header and search artwork and the App Previews: Bruma's
        // run said "12 of 12 languages · about 1 min left" over a full bar
        // for the hour and more its 24 loops and two App Previews took.
        if let extras = run.extrasProgress, !extras.isFinished {
            return makingExtras(run, extras: extras, checkShare: checkShare, now: now)
        }
        let done = if plan.makesScreenshots {
            plan.localeCodes.count { run.localeStatus[$0]?.isDone == true }
        } else {
            // Only the extras: nothing to check but their texts.
            run.extrasProgress?.isFinished == true ? total : 0
        }
        let left = share(of: GuidedMakeSummary.checkMinutes(plan), left: total - done, total: total)
            + AutopilotEstimate.extrasMakingMinutes(for: plan)
        let line = (total == 1
            ? String(localized: "\(done) of 1 language")
            : String(localized: "\(done) of \(total) languages")) + aboutLeft(left)
        return GuidedRunProgress(
            title: String(localized: "Localizing and checking"), fraction: checkShare * fraction(done, total), line: line, minutesLeft: left
        )
    }

    /// "Header and search artwork · 3 of 12 languages · about 9 min left",
    /// then "App Previews · 1 of 2 · about 1 min left"; the time from the
    /// pace so far once something is made.
    private static func makingExtras(
        _ run: AutopilotRun, extras: AutopilotExtrasProgress, checkShare: Double, now: Date
    ) -> GuidedRunProgress {
        let plan = run.plan
        let artworkMinutes = AutopilotEstimate.artworkMinutes(for: plan)
        let previewsMinutes = AutopilotEstimate.previewsMinutes(for: plan)
        let artworkLeft = extras.artworkMinutesLeft(estimate: artworkMinutes, now: now)
        let previewsLeft = extras.arePreviewsDone ? 0 : partLeft(
            done: extras.previewsDone, total: extras.previewsTotal, since: extras.previewsStartedAt, estimate: previewsMinutes, now: now
        )
        let left = max(1, Int((artworkLeft + previewsLeft).rounded(.up)))
        let part: String
        if !extras.isArtworkDone {
            let title = plan.alsoMakes.artworkSize.artworkTitle
            part = extras.artworkTotal == 1 ? title : String(localized: "\(title) · \(extras.artworkDone) of \(extras.artworkTotal) languages")
        } else {
            part = extras.previewsTotal == 1
                ? String(localized: "App Preview")
                : String(localized: "App Previews · \(extras.previewsDone) of \(extras.previewsTotal)")
        }
        let made = artworkMinutes * fraction(extras.artworkDone, extras.artworkTotal, empty: 1)
            + previewsMinutes * fraction(extras.previewsDone, extras.previewsTotal, empty: 1)
        let madeShare = artworkMinutes + previewsMinutes > 0 ? made / (artworkMinutes + previewsMinutes) : 0
        return GuidedRunProgress(
            title: String(localized: "Localizing and checking"), fraction: checkShare + (1 - checkShare) * madeShare,
            line: part + aboutLeft(left), minutesLeft: left
        )
    }

    /// Minutes for what's left of one part: from its pace once some of it
    /// is made, else its share of `estimate`.
    private static func partLeft(done: Int, total: Int, since start: Date?, estimate: Double, now: Date) -> Double {
        guard total > done else { return 0 }
        if let start, done > 0 {
            return now.timeIntervalSince(start) / Double(done) * Double(total - done) / 60
        }
        return estimate * Double(total - done) / Double(max(total, 1))
    }

    // MARK: - Helpers

    /// The App Preview's recordings still to make, as their share of the
    /// plan's recording time.
    static func recordingMinutesLeft(_ run: AutopilotRun) -> Int {
        let recordings = run.plan.recordingTargets.count
        let left = run.remainingRecordings.count
        guard recordings > 0, left > 0 else { return 0 }
        return share(of: AutopilotEstimate.recordingMinutes(for: run.plan), left: left, total: recordings)
    }

    /// From the pace so far: the time each capture took, for what's left.
    static func minutesLeft(done: Int, total: Int, since start: Date?, now: Date) -> Int? {
        guard let start, done > 0, total > done else { return total > done ? nil : 0 }
        let perCapture = now.timeIntervalSince(start) / Double(done)
        return max(1, Int((perCapture * Double(total - done) / 60).rounded(.up)))
    }

    /// A pause longer than this (a problem waiting on the person, the app
    /// quit, Claude Code stopped) counts as only this long.
    static let longestGap: TimeInterval = 10 * 60

    /// When capturing started had nothing paused: the time since the first
    /// capture, with every gap between captures (and since the last one)
    /// cut to `longestGap`. A run left for days used to say "about 4,414 min
    /// left".
    static func activeStart(of times: [Date], now: Date) -> Date? {
        guard var previous = times.first else { return nil }
        var elapsed: TimeInterval = 0
        for time in times.dropFirst() + [now] {
            elapsed += min(max(0, time.timeIntervalSince(previous)), longestGap)
            previous = max(previous, time)
        }
        return now.addingTimeInterval(-elapsed)
    }

    /// The part of `minutes` that `left` of `total` takes: a minute at
    /// least.
    static func share(of minutes: Int, left: Int, total: Int) -> Int {
        let part = Double(minutes) * Double(max(left, 0)) / Double(max(total, 1))
        return max(1, Int(part.rounded(.up)))
    }

    /// "about 6 min", "about 1 h 20 min".
    static func about(_ minutes: Int) -> String {
        guard minutes >= 60 else { return String(localized: "about \(minutes) min") }
        let hours = minutes / 60
        let rest = minutes % 60
        return rest == 0 ? String(localized: "about \(hours) h") : String(localized: "about \(hours) h \(rest) min")
    }

    /// " · about 6 min left", " · about 1 h 20 min left".
    static func aboutLeft(_ minutes: Int) -> String {
        guard minutes > 0 else { return "" }
        guard minutes >= 60 else { return " · " + String(localized: "about \(minutes) min left") }
        let hours = minutes / 60
        let rest = minutes % 60
        return " · " + (rest == 0
            ? String(localized: "about \(hours) h left")
            : String(localized: "about \(hours) h \(rest) min left"))
    }

    private static func fraction(_ done: Int, _ total: Int, empty: Double = 0) -> Double {
        total > 0 ? min(1, Double(done) / Double(total)) : empty
    }
}
