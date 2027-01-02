//
//  AutopilotCenter+Design.swift
//  Atlas
//

import Foundation

/// Picking captures, and the directions: from the design AI, or made from
/// Atlas's starters.
extension AutopilotCenter {
    // MARK: - Pick

    /// Picks another capture for a screen.
    func pick(_ captureID: String, for screenID: String, appID: StoreApp.ID) {
        update(appID) { run in
            guard run.stage == .pick, run.candidates(for: screenID).contains(where: { $0.id == captureID }) else { return }
            run.picks[screenID] = captureID
        }
    }

    /// Use These Picks: on to Design.
    func usePicks(appID: StoreApp.ID, context: AutopilotContext) async {
        guard runs[appID]?.stage == .pick else { return }
        if runs[appID]?.isRecapturing == true {
            await useRecapturePicks(appID: appID, context: context)
            return
        }
        update(appID) { run in
            run.stage = .design
            run.handedBackAt = now()
        }
        await beginDesign(appID, context: context)
    }

    // MARK: - Design

    /// Starts Design. With no design project Atlas makes the three
    /// directions itself; otherwise the design AI is asked through
    /// `next_step`.
    func beginDesign(_ appID: StoreApp.ID, context: AutopilotContext) async {
        guard let run = runs[appID], run.stage == .design else { return }
        update(appID) { run in
            guard !run.plan.showsOnlyCaptures else { return }
            let what = run.designKind.usesDesignAI
                ? String(localized: "Brief ready for \(run.designName ?? DesignProjectKind.claude): \(run.plan.screens.count) captures, \(run.plan.localeCodes.count) languages")
                : String(localized: "Making directions from Atlas’s starters")
            run.appendLog(what, kind: .command, at: now())
            for line in run.plan.briefExtrasLines { run.appendLog(line, kind: .command, at: now()) }
        }
        // Keep the current template: Atlas adds it, nothing to design.
        let maker = StarterDirectionMaker(context: context, now: now)
        let keeps = run.plan.makesScreenshots && run.plan.screenshotStyle == .keep
        let kept = keeps ? await maker.keptDirection(for: run) : nil
        if let kept {
            await addStarterDirection(checked(kept, of: run, context: context), appID: appID)
        } else if keeps {
            // A set without a template has no look to keep: the run designs
            // directions to choose from, rather than wait for one nobody
            // makes.
            update(appID) { $0.plan.runChoice.shotStyle = .free }
        }
        guard !holdsStages else { return }
        guard !run.designKind.usesDesignAI else {
            if kept != nil { await advance(appID, context: context) }
            return
        }
        let directions = kept == nil ? await maker.directions(for: run) : []
        for direction in directions {
            await addStarterDirection(checked(direction, of: run, context: context), appID: appID)
        }
        await advance(appID, context: context)
    }

    /// The assistant read the brief (`get_design_brief`): Design shows it's
    /// designing, and the log says so once each time the person hands the
    /// design over (Use These Picks, Ask for Changes).
    func noteBriefRead(appID: StoreApp.ID, by client: String) {
        update(appID) { run in
            guard run.stage == .design else { return }
            let handedOver = run.handedBackAt ?? run.startedAt ?? .distantPast
            let isFirst = (run.briefReadAt ?? .distantPast) < handedOver
            run.briefReadAt = now()
            guard isFirst else { return }
            let what = if run.revision != nil {
                String(localized: "\(client) read the brief and is making your changes")
            } else if run.directionsLeft == 1 {
                String(localized: "\(client) is designing the last direction")
            } else {
                String(localized: "\(client) is designing \(run.directionsLeft) directions")
            }
            run.appendLog(what, kind: .command, at: now())
        }
    }

    private func addStarterDirection(_ direction: AutopilotDirection, appID: StoreApp.ID) {
        update(appID) { run in
            guard run.stage == .design else { return }
            run.directions.append(direction)
            run.appendLog(String(localized: "Direction \(run.directions.count) · \(direction.name) → template ready"), kind: .event, at: now())
        }
    }

    /// A direction from the design AI. Moves on once every one has arrived.
    func addDirection(_ direction: AutopilotDirection, appID: StoreApp.ID, context: AutopilotContext) async throws {
        guard let run = runs[appID], run.stage == .design else {
            throw AutopilotError(String(localized: "The run isn’t designing now. Call next_step to see what Atlas wants."))
        }
        guard run.revision == nil else {
            throw AutopilotError(String(localized: "The person asked for changes: send them with revise_direction."))
        }
        guard !run.hasAllDirections else {
            throw AutopilotError(String(localized: "Every direction has arrived. Revise one with revise_direction when next_step asks."))
        }
        let direction = await checked(direction, of: run, context: context)
        update(appID) { run in
            run.directions.append(direction)
            // Without screenshots, a direction is its header and search.
            let sent = run.directionTitle
            run.appendLog(String(localized: "Direction \(run.directions.count) · \(direction.name) → \(sent) sent to Atlas"), kind: .event, at: now())
        }
        await advance(appID, context: context)
    }

    /// Ask for Changes: the note goes back to the design AI.
    func requestRevision(_ note: String, appID: StoreApp.ID) {
        let note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !note.isEmpty else { return }
        update(appID) { run in
            guard run.stage == .choose, run.designKind.usesDesignAI else { return }
            run.revision = AutopilotRevisionRequest(note: note, askedAt: now())
            run.stage = .design
            run.handedBackAt = now()
            run.appendLog(String(localized: "Asked for changes: “\(note)”"), kind: .command, at: now())
        }
    }

    /// What a revision sent beside its template; what it left out stays.
    private static func take(rationale: String?, link: String?, layers: SuggestionLayers?, into direction: inout AutopilotDirection) {
        if let rationale, !rationale.isEmpty { direction.rationale = rationale }
        if let link, !link.isEmpty { direction.link = link }
        if let layers { direction.layers = layers }
    }

    /// A revised direction from the design AI: back to Choose after the
    /// last one (`isLast`), so a note about every direction gets all of
    /// them.
    func reviseDirection(
        _ directionID: String,
        template: ScreenshotTemplate,
        extras: (artwork: ScreenshotTemplate?, preview: ScreenshotTemplate?) = (nil, nil),
        artworkDesign: AutopilotArtworkDesign? = nil,
        rationale: String?,
        link: String?,
        layers: SuggestionLayers? = nil,
        isLast: Bool = true,
        appID: StoreApp.ID,
        context: AutopilotContext
    ) async throws {
        guard let run = runs[appID], run.stage == .design, run.revision != nil else {
            throw AutopilotError(String(localized: "No change was asked for. Call next_step to see what Atlas wants."))
        }
        guard run.directions.contains(where: { $0.id == directionID }) else {
            let ids = run.directions.map { "\($0.id) (\($0.name))" }.formatted(.list(type: .or))
            throw AutopilotError(String(localized: "No direction “\(directionID)” in this run; it has \(ids)."))
        }
        let checks = await AutopilotLocalizer(context: context, now: now()).directionChecks(for: template, of: run)
        update(appID) { run in
            guard let index = run.directions.firstIndex(where: { $0.id == directionID }) else { return }
            run.directions[index].template = template
            if let artwork = extras.artwork { run.directions[index].artworkTemplate = artwork }
            if let preview = extras.preview { run.directions[index].previewTemplate = preview }
            if let artworkDesign { run.directions[index].artworkDesign = artworkDesign.laid(over: run.directions[index].artworkDesign) }
            run.directions[index].isRevised = true
            run.directions[index].checks = checks
            run.directions[index].receivedAt = now()
            Self.take(rationale: rationale, link: link, layers: layers, into: &run.directions[index])
            let name = run.directions[index].name
            let sent = run.directionTitle
            var revised = run.revision?.revisedIDs ?? []
            if !revised.contains(directionID) { revised.append(directionID) }
            run.revision?.revisedIDs = revised
            // A note for concepts too waits for them (and their loops).
            let conceptsLeft = run.revision.map(run.conceptsLeft) ?? []
            guard isLast, conceptsLeft.isEmpty else {
                run.appendLog(String(localized: "\(name) revised → \(sent) sent to Atlas; more on the way"), kind: .event, at: now())
                return
            }
            run.revision = nil
            run.stage = .choose
            run.appendLog(String(localized: "\(name) revised → \(sent) sent to Atlas"), kind: .event, at: now())
        }
    }

    /// The direction with its language checks.
    private func checked(_ direction: AutopilotDirection, of run: AutopilotRun, context: AutopilotContext) async -> AutopilotDirection {
        var direction = direction
        direction.checks = await AutopilotLocalizer(context: context, now: now()).directionChecks(for: direction.template, of: run)
        return direction
    }
}
