//
//  ScreenshotStudioModel+Guided.swift
//  Atlas
//

import Foundation

/// The guided Autopilot: which front shows, the setup steps' changes,
/// Review & approve's approvals and checks, and Approve All, which hands
/// the set to the app-wide Review & Push: nothing is pushed from here.
extension ScreenshotStudioModel {
    // MARK: - Steps

    /// The step the guided sheet shows.
    var guidedStep: GuidedStep { GuidedStep.step(of: run, setup: guided.setupStep) }

    /// The Screenshots page's strip for the guided front. Between runs it
    /// says what the assistant sent for the next plan.
    func guidedStrip(assistant: String?) -> AutopilotStripContent {
        var strip = AutopilotStripContent.guided(
            run: run, appName: app.name, assistant: assistant, designProject: designProject, hasNewSet: hasNewSet,
            stall: stall, now: autopilot?.now() ?? .now, family: family
        )
        if [nil, .plan, .ready].contains(run?.stage), let line = planProposalsLine { strip.text += " " + line }
        return strip
    }

    /// The stepper's position (between Choose and Review & push while
    /// localizing).
    var guidedPosition: Double { GuidedStep.position(of: run, setup: guided.setupStep) }

    // MARK: - Setup

    /// Start…, Continue Setup… and New Run…: a new plan starts at What to
    /// make with the guided stops; an open plan or a run in progress opens
    /// where it is.
    func runGuidedAutopilot() {
        guard !SampleGuide.stopsPictures() else { return }
        let before = run?.id
        runAutopilot()
        guard let run, run.stage == .plan, run.id != before else { return }
        guided.reset()
        updatePlan { GuidedDefaults.apply(to: &$0) }
    }

    /// The Screenshots page's "Open Autopilot…": a run under way opens as
    /// it is, one waiting at Review & push included; with none (or one
    /// being set up) it sets one up. `runGuidedAutopilot` would replace a
    /// run at Review with a new plan: Alba's 218 images left Review.
    func openOrStartGuidedAutopilot() {
        guard let stage = run?.stage, stage != .plan else { return runGuidedAutopilot() }
        openAutopilot()
    }

    /// The toolbar's Make Screenshots…, Make the App Preview… and Make
    /// Header and Search Artwork…: a run under way opens as it is; a new
    /// plan makes only `part`, when one is given and the app can have it.
    func openGuidedAutopilot(making part: GuidedReviewPart?) {
        let before = run?.id
        openOrStartGuidedAutopilot()
        guard let part, guidedMakeableParts.contains(part), let run, run.stage == .plan, run.id != before else { return }
        for other in GuidedReviewPart.allCases {
            setGuidedMakes(other, other == part)
        }
    }

    /// What a run can make for the app, by the pieces its own device has:
    /// the App Preview where Autopilot can record it, the header and search
    /// artwork where the App Store shows them.
    var guidedMakeableParts: [GuidedReviewPart] {
        let pieces = family.mainDevice.spec.pieces
        return GuidedReviewPart.allCases.filter { part in
            switch part {
            case .screenshots: true
            case .artwork: pieces.hasHeaderAndSearch
            case .appPreview: pieces.recordsAppPreview
            }
        }
    }

    /// What to make's cards.
    func setGuidedMakes(_ part: GuidedReviewPart, _ isOn: Bool) {
        guard let current = run, !isOn || guidedMakeableParts.contains(part) else { return }
        let devices = planDevices(current.plan)
        let canReuse = current.keptFrom != nil
        updatePlan { GuidedDefaults.setMakes(part, isOn, in: &$0, devices: devices, canReuse: canReuse) }
    }

    /// Start Autopilot from the plan, asking once to send "Autopilot needs
    /// you" notifications.
    func startGuided() {
        if autopilot?.holdsStages != true { AutopilotTurnNotifier.shared.requestAuthorization() }
        start()
    }

    /// "On the App Store now: Caption above device · template v4".
    var guidedLiveLookText: String {
        Self.liveLookText(
            template: screenshots.document?.template?.name, app: app.name, version: keptTemplateVersion,
            isLive: screenshots.live.screenshotSets.contains(where: { !$0.screenshots.isEmpty })
        )
    }

    /// The set's look, and whether it's on the App Store: Bruma's said
    /// "On the App Store now: Bruma… Caption above device · template v1"
    /// with nothing pushed yet, and the app's name in front of the look's.
    static func liveLookText(template: String?, app: String, version: Int?, isLive: Bool) -> String {
        guard var name = template else {
            return isLive
                ? String(localized: "On the App Store now: screenshots made outside Atlas")
                : String(localized: "On the App Store now: no screenshots yet")
        }
        // A starter is named "Bruma – Gay Dating Nearby · Caption above device".
        if name.hasPrefix(app + " · ") { name.removeFirst(app.count + 3) }
        let look = version.map { String(localized: "\(name) · template v\($0)") } ?? name
        return isLive ? String(localized: "On the App Store now: \(look)") : String(localized: "Your look so far: \(look), not on the App Store yet")
    }

    /// The live set's first screenshots on iPhone (or the device the app
    /// has instead) in the primary language, for What to make and Keep your
    /// current look.
    func guidedLiveShots(count: Int) -> [StudioShot] {
        var builder = builder
        builder.choice = .live
        builder.displayType = family.mainDisplay
        builder.locale = primaryLocale.code
        let shots = builder.preview().shots.filter { shot in
            if case .none = shot.image { return false }
            return true
        }
        return Array(shots.prefix(count))
    }

    // MARK: - Choose

    /// Ask for Changes… on one screenshot look: the note names it, and only
    /// the looks go back to the design AI; the headers stay as they are.
    func askForChanges(_ note: String, to direction: AutopilotDirection) {
        let trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let run else { return }
        let named = Self.directionNote(trimmed, name: direction.name)
        if run.usesConcepts {
            // No concepts: the note is for the directions only.
            autopilot?.requestConceptChanges(named, conceptIDs: [], forDirections: true, appID: app.id)
        } else {
            autopilot?.requestRevision(named, appID: app.id)
        }
        viewedStep = nil
        let goOn = goingOn()
        Task { await goOn() }
    }

    /// "For “Night Ink”: bigger headline".
    static func directionNote(_ note: String, name: String) -> String {
        String(localized: "For “\(name)”: \(note)")
    }

    // MARK: - Review & push

    /// The parts the run makes, in tab order.
    var guidedParts: [GuidedReviewPart] {
        run.map { GuidedReviewPart.parts(of: $0.plan) } ?? []
    }

    func isApproved(_ part: GuidedReviewPart) -> Bool {
        run?.guidedReview?.isApproved(part) == true
    }

    /// The tab shown: the one chosen, else the first not approved yet.
    var guidedShownPart: GuidedReviewPart? {
        let parts = guidedParts
        if let part = guided.reviewPart, parts.contains(part) { return part }
        return parts.first { !isApproved($0) } ?? parts.first
    }

    var guidedApprovedCount: Int { guidedParts.count(where: isApproved) }

    /// The run is ready and every part is approved or can be, with no
    /// caption proposal waiting: Approve All can go.
    var canApproveAllGuided: Bool {
        run?.stage == .ready && !guidedParts.isEmpty && !isApprovingAllGuided && guidedCaptionProposals.isEmpty
            && guidedParts.allSatisfy { isApproved($0) || canApprove($0) }
    }

    /// The assistants' caption proposals waiting that change the run's
    /// screenshots: the screenshots wait for the person to decide them.
    var guidedCaptionProposals: [ScreenshotProposal] {
        guard let run else { return [] }
        return GuidedReviewChecks.waitingCaptionProposals(screenshots.document?.waitingProposals ?? [], for: run)
    }

    /// Accept on a caption proposal in the checks: its captions are
    /// written, and the screenshots show them.
    func acceptGuidedProposal(_ id: String) async {
        guard var document = screenshots.document else { return }
        document.acceptCaptions(of: id, date: .now)
        await screenshots.commit(document)
    }

    /// Reject on a caption proposal in the checks.
    func rejectGuidedProposal(_ id: String) async {
        guard var document = screenshots.document else { return }
        document.rejectProposal(id, date: .now)
        await screenshots.commit(document)
    }

    /// A watched part can't be approved while the design source revises
    /// it or Atlas makes it again; the screenshots, while a caption
    /// proposal for them waits.
    func canApprove(_ part: GuidedReviewPart) -> Bool {
        guard let run else { return false }
        if part == .screenshots, !guidedCaptionProposals.isEmpty { return false }
        guard GuidedReviewPart.watched(in: run).contains(part) else { return run.stage == .ready || run.stage == .watchPreview }
        return run.previewReview?.isBusy != true && !AutopilotCenter.loopIsBusy(run)
    }

    /// Approve (or take back) a part; on to the next one not approved.
    /// Approving the last part Watch the App Preview holds approves it,
    /// and the run is ready to push.
    func toggleApproval(_ part: GuidedReviewPart) {
        guard let autopilot else { return }
        let approving = !isApproved(part)
        autopilot.update(app.id) { run in
            var review = run.guidedReview ?? AutopilotGuidedReview()
            review.toggle(part)
            run.guidedReview = review
        }
        guard approving, let run else { return }
        if let next = guidedParts.first(where: { !isApproved($0) }) { guided.reviewPart = next }
        let watched = GuidedReviewPart.watched(in: run)
        if !watched.isEmpty, watched.allSatisfy(isApproved) { approvePreview() }
    }

    /// The checks beside `part`.
    func guidedChecks(for part: GuidedReviewPart) -> [GuidedCheck] {
        guard let run else { return [] }
        return GuidedReviewChecks.checks(for: part, run: run, previews: runPreviews, app: app.name, proposals: guidedCaptionProposals)
    }

    /// Looks Good on a shortened caption.
    func confirmShortenings(_ check: GuidedCheck) {
        autopilot?.update(app.id) { run in
            var review = run.guidedReview ?? AutopilotGuidedReview()
            review.confirm(check.shortenings)
            run.guidedReview = review
        }
    }

    /// Edit… on a shortened caption, and Edit Captions…: the Captions
    /// tab, where every language's captions are.
    func editGuidedCaptions() {
        isAutopilotPresented = false
        screenshots.tab = .captions
    }

    /// The new set's screenshots in `locale` on `device`.
    func guidedNewShots(locale: String, device: ScreenshotDisplayType) -> [StudioShot] {
        var builder = builder
        builder.choice = .new
        builder.displayType = device
        builder.locale = locale
        return builder.preview().shots
    }

    /// Review & push's screenshots full size, from `index`: "English (U.S.)
    /// · iPhone 6.9″ · 1320 × 2868 · not pushed".
    func openGuidedShots(_ shots: [StudioShot], locale: String, device: ScreenshotDisplayType, at index: Int) {
        show(guidedViewerItems(shots, locale: locale, device: device), at: index)
        viewerReviewDevice = viewer == nil ? nil : device
    }

    private func guidedViewerItems(_ shots: [StudioShot], locale: String, device: ScreenshotDisplayType) -> [StudioViewerItem] {
        let language = StoreLocaleCatalog.locale(code: locale)?.name ?? locale
        return shots.map { shot in
            StudioViewerItem(
                id: "guided.\(shot.slot)", title: shot.label,
                subtitle: [language, device.title, shot.pixelSize.title, String(localized: "not pushed")].joined(separator: " · "),
                content: .shot(shot)
            )
        }
    }

    /// The viewer's language switch over Review & push's screenshots: the
    /// same screen in `code`, and the strip behind it too.
    func setViewerReviewLocale(_ code: String) {
        guided.reviewLocale = code
        guard let device = viewerReviewDevice, let index = viewer?.index else { return }
        let items = guidedViewerItems(guidedNewShots(locale: code, device: device), locale: code, device: device)
        guard !items.isEmpty else { return }
        viewer = StudioViewer(items: items, index: min(index, items.count - 1))
    }

    /// The languages the viewer offers over Review & push's screenshots:
    /// the ones side by side, and the one shown when it's from the menu.
    var viewerReviewLocales: [String] {
        let picked = guidedReviewLocales
        let shown = guidedReviewLocale
        return picked.contains(shown) ? picked : picked + [shown]
    }

    /// The devices Review & push shows the screenshots on: the plan's that
    /// have a set.
    var guidedReviewDevices: [ScreenshotDisplayType] {
        guard let plan = run?.plan else { return [] }
        return GuidedTemplatePreviewDevices.order.filter { plan.displayTypes.contains($0) && ScreenshotDisplayType.studio.contains($0) }
    }

    /// The new set's header and search (or the one image) in `locale`.
    /// The run's header or search artwork couldn't be made: Review & push
    /// says why, with Make Again.
    var guidedArtworkMissing: GuidedArtworkMissing? {
        run.flatMap { GuidedArtworkMissing(run: $0, extras: screenshots.document?.extras) }
    }

    func guidedArtwork(locale: String) -> [StudioArtworkItem] {
        guard let document = screenshots.document, let extras = document.extras, let size = extras.artworkSize else { return [] }
        let template = document.template ?? conceptLook
        return [size.headerKind, size.searchKind].compactMap(\.self).reduce(into: []) { items, kind in
            guard !items.contains(where: { $0.kind == kind }) else { return }
            items.append(artworkItem(extras.place(kind), template: template, locale: locale))
        }
    }

    /// The languages Review & push offers side by side; the rest go in a
    /// menu.
    var guidedReviewLocales: [String] {
        guard let plan = run?.plan else { return [primaryLocale.code] }
        return GuidedPreviewLocales.pick(from: plan.localeCodes, primary: plan.primaryLocale)
    }

    var guidedReviewLocale: String {
        guard let plan = run?.plan else { return primaryLocale.code }
        if let locale = guided.reviewLocale, plan.localeCodes.contains(locale) { return locale }
        return plan.primaryLocale
    }

    // MARK: - Approve All

    var isApprovingAllGuided: Bool { guided.isApprovingAll }

    /// Approve All (board 57): every part is approved and the set's
    /// images and extras wait in Review & Push, top right, with every
    /// other change, where they're pushed like the rest; Autopilot never
    /// pushes. Returns whether they joined: Autopilot then closes on
    /// Screenshots with a toast that says so, and nothing opens by
    /// itself. When there's nothing to push, it says why and stays.
    @discardableResult
    func approveAllGuided(with push: PushController) async -> Bool {
        guard canApproveAllGuided else { return false }
        let controller = push.screenshots
        guided.approveAllError = nil
        guided.isApprovingAll = true
        defer { guided.isApprovingAll = false }
        await controller.loadPlan(for: app)
        let plans = controller.plans(for: [app.id])
        let extras = controller.extras.plans(for: [app.id])
        let hasImages = plans.contains { !$0.items.isEmpty }
        let hasExtras = extras.contains { !controller.extras.checkedItems(in: $0).isEmpty }
        guard hasImages || hasExtras else {
            guided.approveAllError = plans.first?.blockedReason
                ?? String(localized: "Nothing new to push: App Store Connect already has all of it.")
            return false
        }
        approveRemainingParts(at: autopilot?.now() ?? .now)
        handOverApproved()
        return true
    }

    /// Approves what isn't yet (the watched parts' approval approves the
    /// App Preview too) and marks the set as handed to Review & Push.
    func approveRemainingParts(at date: Date) {
        for part in guidedParts where !isApproved(part) {
            toggleApproval(part)
        }
        autopilot?.update(app.id) { run in
            var review = run.guidedReview ?? AutopilotGuidedReview()
            review.approvedAllAt = date
            run.guidedReview = review
        }
    }

    /// After Approve All: Autopilot closes on Screenshots, whose toast says
    /// the set waits in Review & Push (its button opens it). The toolbar's
    /// Review & Push shows the count; nothing is pushed until it's pressed.
    func handOverApproved() {
        isAutopilotPresented = false
        screenshots.captionToast = ToastMessage(
            text: run.map { Self.approvedToastText($0.plan) } ?? Self.approvedToastText(nil),
            actionTitle: String(localized: "Review & Push")
        )
    }

    /// "Approved: 12 screenshots and 1 App Preview in 3 languages wait in
    /// Review & Push, top right."
    static func approvedToastText(_ plan: AutopilotPlan?) -> String {
        guard let plan, let what = GuidedMakeSummary.pushed(plan) else {
            return String(localized: "Approved: the new set waits in Review & Push.")
        }
        return String(localized: "Approved: \(what) wait in Review & Push.")
    }

    /// Open Review & Push… and Show Progress… at Done: the app-wide Review
    /// & Push, the toolbar's, with the set among the other changes (or the
    /// push's progress while one goes).
    func openReviewPush(_ navigator: WorkspaceNavigator?) {
        isAutopilotPresented = false
        navigator?.isReviewPresented = true
    }
}
