//
//  BackgroundWorkTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

@MainActor
@Suite("BackgroundWork")
struct BackgroundWorkTests {
    private let now = AutopilotTestFixtures.now
    private let lumen = DebugFixtures.apps.first { $0.id == DebugFixtures.AppID.lumen }!
    private let tempo = DebugFixtures.apps.first { $0.id == DebugFixtures.AppID.tempo }!

    private func defaults() -> UserDefaults {
        let name = "BackgroundWorkTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    private func work(
        autopilot: AutopilotCenter = AutopilotCenter(),
        preferences: AppPreferences = AppPreferences(defaults: nil),
        artwork: EventArtworkStudio = EventArtworkStudio(),
        pageShots: PageShotsStudio = PageShotsStudio(),
        pictures: PromotedPictureStudio = PromotedPictureStudio(),
        releaseProposals: ReleaseProposalStore = ReleaseProposalStore(),
        defaults: UserDefaults? = nil,
        clock: @escaping () -> Date
    ) -> BackgroundWork {
        BackgroundWork(
            push: PushController(queue: ChangeQueue(), history: PushHistory()),
            changes: ChangeQueue(),
            suggestions: FieldSuggestionStore(),
            preferences: preferences,
            autopilot: autopilot,
            reviews: ReviewsStore(),
            releases: ReleaseStore(),
            releaseProposals: releaseProposals,
            analytics: AnalyticsStore(),
            artwork: artwork,
            pageShots: pageShots,
            pictures: pictures,
            defaults: defaults,
            now: clock
        )
    }

    // MARK: - A page's screenshots (board 52)

    /// Autopilot laying out a page's set behind a hidden sheet is a job
    /// with its bar; while Claude Code plans it, the line says so without
    /// one. Atlas asks before quitting either.
    @Test func aPagesScreenshotsAreAJobWhileUnderWay() throws {
        let pageShots = PageShotsStudio()
        let work = work(pageShots: pageShots) { [now] in now }
        work.library = [lumen, tempo]
        #expect(!work.isBusy)
        var run = PageShotsTestFixtures.run(stage: .making, plan: PageShotsTestFixtures.plan(count: 4))
        run.images = [PageShotsImage(locale: "en-US", displayType: .iPhone, position: 0, fileName: "1.png", fileSize: 1, checksum: "x", fits: true)]
        pageShots.begin(run)
        let job = try #require(work.snapshot.jobs.first { $0.kind == .pageScreenshots })
        #expect(job.title == "Autopilot · “Private diary” screenshots")
        #expect(job.fraction == 0.25)
        #expect(job.detail == "Lumen Journal · 1 of 4 screenshots ready")
        #expect(work.isBusy)

        pageShots.update(run.key) { $0.stage = .planning }
        #expect(work.snapshot.jobs.first { $0.kind == .pageScreenshots }?.fraction == nil)
        pageShots.update(run.key) { $0.stage = .result }
        #expect(!work.snapshot.jobs.contains { $0.kind == .pageScreenshots })
        #expect(!work.isBusy)
    }

    // MARK: - Event artwork (board 47)

    /// Claude drawing behind a hidden sheet is a job; its concepts
    /// waiting to be chosen are a "Needs you" line, the dot on the icon.
    @Test func eventArtworkIsAJobThenANeed() throws {
        let artwork = EventArtworkStudio()
        var run = EventArtworkRun(
            appID: lumen.id, eventID: "winter", eventName: "Winter Reflection 2026", brief: "Snow.", style: .newLook, locales: ["en-US"]
        )
        run.step = .making
        run.isHidden = true
        artwork.begin(run)
        let work = work(artwork: artwork) { [now] in now }
        work.library = [lumen]
        let job = try #require(work.snapshot.jobs.first)
        #expect(job.kind == .eventArtwork)
        #expect(job.title == "Claude · Winter Reflection 2026")
        #expect(job.detail == "0 of 3 concepts ready")
        #expect(work.isBusy)
        #expect(work.needs.isEmpty)
        let concept = EventArtworkConcept(id: "a", name: "Path", why: "", client: "Claude Code", stills: [], arrivedAt: now)
        artwork.update(run.key) { run in
            run.step = .choose
            run.concepts = [concept, concept, concept]
        }
        #expect(work.snapshot.jobs.isEmpty)
        let need = try #require(work.needs.first)
        #expect(need.title == "3 concepts are ready for “Winter Reflection 2026”")
        #expect(need.detail == "Choose one to finish the event’s images")
        #expect(need.destination == .eventArtwork(appID: lumen.id, eventID: "winter"))
        #expect(work.snapshot.state == .needsYou)
    }

    // MARK: - A purchase's picture (board 110)

    /// As event artwork: a job while it's drawn, a "Needs you" line once
    /// the person has pictures to choose from, gone when they were seen.
    @Test func aPurchasesPictureIsAJobThenANeed() throws {
        let pictures = PromotedPictureStudio()
        let key = PromotedPictureRun.Key(appID: lumen.id, owner: PromotedTestData.annual)
        pictures.begin(PromotedPictureRun(key: key, purchaseName: "Lumen Plus Annual", productID: "lumen.annual", client: "Claude Code", startedAt: now))
        let work = work(pictures: pictures) { [now] in now }
        work.library = [lumen, tempo]
        let job = try #require(work.snapshot.jobs.first)
        #expect(job.kind == .promotedPicture)
        #expect(job.title == "Claude · Lumen Plus Annual")
        #expect(job.detail == "Lumen Journal · 0 of 3 pictures ready")
        #expect(work.isBusy)
        #expect(work.needs.isEmpty)
        for number in 1...3 {
            pictures.add(PromotedPictureProposal(file: PromotedTestData.file("\(number).png"), idea: "", arrivedAt: now), to: key)
        }
        #expect(work.snapshot.jobs.isEmpty)
        #expect(!work.isBusy)
        let need = try #require(work.needs.first)
        #expect(need.title == "3 pictures are ready for “Lumen Plus Annual”")
        #expect(need.detail == "Lumen Journal · Choose the one the App Store shows")
        #expect(need.destination == .promoted(appID: lumen.id))
        #expect(work.snapshot.state == .needsYou)
        pictures.watch(lumen.id)
        #expect(work.needs.isEmpty)
    }

    @Test func quietWithNothingRunningOrWaiting() {
        let work = work { [now] in now }
        work.library = [lumen]
        let snapshot = work.snapshot
        #expect(snapshot.jobs.isEmpty)
        #expect(snapshot.needs.isEmpty)
        #expect(snapshot.state == .idle)
        #expect(snapshot.quietTitle == "Everything is up to date")
        #expect(!work.isBusy)
    }

    @Test func anAutopilotRunWaitingOnThePersonIsANeed() {
        // The fixtures' runs are Lumen Journal's.
        let run = AutopilotTestFixtures.run(.choose)
        let work = work(autopilot: AutopilotCenter(runs: [lumen.id: run])) { [now] in now }
        work.library = [lumen, tempo]
        #expect(work.needs.map(\.title) == ["Choose the look for Lumen Journal’s screenshots"])
        #expect(work.needs.first?.destination == .section(.screenshots, appID: lumen.id))
        #expect(work.iconState == .needsYou)
    }

    @Test func anAutopilotRunAtWorkIsAJobUntilItGoesQuiet() {
        let run = AutopilotTestFixtures.run(.capture)
        let work = work(autopilot: AutopilotCenter(runs: [lumen.id: run])) { [now] in now }
        work.library = [lumen]
        let jobs = work.jobs(at: now.addingTimeInterval(60))
        #expect(jobs.map(\.kind) == [.autopilot])
        #expect(jobs.first?.title.hasPrefix("Autopilot · ") == true)
        #expect(work.isBusy)
        // Nothing heard for longer than the limit: its Claude Code stopped.
        #expect(work.jobs(at: now.addingTimeInterval(BackgroundWork.autopilotQuietLimit + 60)).isEmpty)
    }

    @Test func checkNowRecordsWhenAndShowsAsAJobMeanwhile() async {
        let work = work { [now] in now }
        var kindsDuringCheck: [BackgroundJob.Kind] = []
        work.checkHandler = { [work] in
            kindsDuringCheck = work.jobs(at: .now).map(\.kind)
            return nil
        }
        await work.check()
        #expect(kindsDuringCheck == [.check])
        #expect(work.lastCheckedAt == now)
        #expect(work.connectionProblem == nil)
        #expect(!work.isChecking)
    }

    @Test func aRefusedKeyIsCantConnectUntilACheckWorks() async {
        let work = work { [now] in now }
        work.checkHandler = { "App Store Connect rejected this key (401)." }
        await work.check()
        #expect(work.iconState == .cantConnect)
        #expect(work.snapshot.quietTitle == "App Store Connect rejected this key (401).")
        work.checkHandler = { nil }
        await work.check()
        #expect(work.iconState == .idle)
    }

    @Test func withoutAWindowToCheckFromNothingHappens() async {
        let work = work { [now] in now }
        await work.check()
        #expect(work.lastCheckedAt == nil)
    }

    @Test func pausingIsRememberedAndStopsTheSchedule() {
        let defaults = defaults()
        let work = work(defaults: defaults) { [now] in now }
        #expect(work.nextCheckAt == now)
        work.setPaused(true)
        #expect(work.iconState == .paused)
        #expect(work.nextCheckAt == nil)
        #expect(work.snapshot.checkLine == "Not checked yet · paused")
        let relaunched = self.work(defaults: defaults) { [now] in now }
        #expect(relaunched.isPaused)
    }

    @Test func theLastCheckIsRemembered() async {
        let defaults = defaults()
        let work = work(defaults: defaults) { [now] in now }
        work.checkHandler = { nil }
        await work.check()
        let relaunched = self.work(defaults: defaults) { [now] in now }
        #expect(relaunched.lastCheckedAt == now)
        #expect(relaunched.nextCheckAt == now.addingTimeInterval(3600))
    }

    @Test func onlyWhenAskedHasNoNextCheck() {
        let preferences = AppPreferences(defaults: nil)
        preferences.checkInterval = .onlyWhenAsked
        let work = work(preferences: preferences) { [now] in now }
        #expect(work.nextCheckAt == nil)
        #expect(work.snapshot.checkLine == "Not checked yet · checks only when you ask")
    }

    @Test func openingGoesThroughTheWindow() {
        let work = work { [now] in now }
        var opened: [BackgroundDestination] = []
        work.openHandler = { opened.append($0) }
        work.open(.reviewPush)
        #expect(opened == [.reviewPush])
    }

    @Test func detachForgetsTheAccount() async {
        let work = work { [now] in now }
        work.library = [lumen]
        work.checkHandler = { "offline" }
        await work.check()
        work.detach()
        #expect(work.library.isEmpty)
        #expect(work.checkHandler == nil)
        #expect(work.connectionProblem == nil)
    }
}
