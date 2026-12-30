//
//  ChangeAppStore.swift
//  Atlas
//

import Foundation
import Observation

/// Every change Change the App… made (board 100), from the run on its
/// branch to the build that includes it: what the sheet shows, what Next
/// up says after it closes (“Waiting for a build with the fix”, “Build 45
/// includes the fix”), and what Results follows. JSON in Application
/// Support when given a directory; in memory otherwise (tests, DEBUG
/// scenes).
@MainActor
@Observable
final class ChangeAppStore {
    static let shared = ChangeAppStore(directory: sharedDirectory)

    static var defaultDirectory: URL {
        URL.applicationSupportDirectory.appending(path: "Atlas/AppChanges")
    }

    private static var sharedDirectory: URL? {
        #if DEBUG
        if UnitTestHost.isRunning || DebugScene.requestedID != nil { return nil }
        #endif
        return defaultDirectory
    }

    /// Oldest first.
    private(set) var links: [ChangeAppLink] = []
    /// The sheet the workspace shows: what it asks for, and the change
    /// once one started.
    var presented: ChangeAppPresentation?
    @ObservationIgnored private let directory: URL?
    @ObservationIgnored var now: () -> Date = { .now }

    init(directory: URL? = nil) {
        self.directory = directory
        guard let directory, let data = try? Data(contentsOf: Self.file(in: directory)) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        links = (try? decoder.decode([ChangeAppLink].self, from: data)) ?? []
    }

    // MARK: - Reading

    func link(_ id: ChangeAppLink.ID?) -> ChangeAppLink? {
        guard let id else { return nil }
        return links.first { $0.id == id }
    }

    func links(appID: StoreApp.ID) -> [ChangeAppLink] {
        links.filter { $0.appID == appID }
    }

    /// The newest change made for a finding.
    func link(forFinding findingID: String, appID: StoreApp.ID) -> ChangeAppLink? {
        links.last { $0.appID == appID && $0.request.findingID == findingID }
    }

    /// The newest change made for a grow plan's step.
    func link(forStep stepID: GrowPlanStep.ID, appID: StoreApp.ID) -> ChangeAppLink? {
        links.last { $0.appID == appID && $0.request.planStepID == stepID }
    }

    /// The changes Atlas follows into a build: Next up lists these.
    func followed(appID: StoreApp.ID) -> [ChangeAppLink] {
        links(appID: appID).filter(\.phase.isFollowingBuild)
    }

    /// The changes that still wait for their build, in any app: the
    /// workspace looks for builds while there's one.
    func waiting(appID: StoreApp.ID) -> [ChangeAppLink] {
        links(appID: appID).filter { $0.phase == .waitingForBuild }
    }

    // MARK: - The sheet

    /// Change the App…: the change already made for the same finding or
    /// step, or a new one to start.
    func present(_ request: ChangeAppRequest) {
        guard !SampleGuide.stops(.code) else { return }
        let existing = request.findingID.flatMap { link(forFinding: $0, appID: request.appID) }
            ?? request.planStepID.flatMap { link(forStep: $0, appID: request.appID) }
        presented = ChangeAppPresentation(request: request, linkID: existing?.id)
    }

    /// Show Changes: the sheet on a change made before.
    func present(linkID: ChangeAppLink.ID) {
        guard !SampleGuide.stops(.code), let link = link(linkID) else { return }
        presented = ChangeAppPresentation(request: link.request, linkID: linkID)
    }

    // MARK: - Writing

    /// Start on a Branch: a new change, its branch named from the title.
    func begin(_ request: ChangeAppRequest, folder: String, baseBranch: String?) -> ChangeAppLink {
        let taken = Set(links(appID: request.appID).map(\.branch))
        let link = ChangeAppLink(
            id: "change-\(UUID().uuidString.prefix(8).lowercased())", request: request,
            branch: ChangeAppTitle.branch(for: request.title, taken: taken), baseBranch: baseBranch, projectFolder: folder, startedAt: now()
        )
        links.append(link)
        if presented?.request == request { presented?.linkID = link.id }
        changed()
        return link
    }

    /// The run working on the change: a new one, or Try Again's.
    func attach(runID: UUID, to linkID: ChangeAppLink.ID) {
        update(linkID) { link in
            link.runID = runID
            link.phase = .running
            link.report = nil
            link.runProblem = nil
            link.runProblemDetail = nil
            link.finishedAt = nil
        }
    }

    /// Claude Code couldn't start (no helper, no folder): the sheet says
    /// so, amber, and the prompt is on the clipboard.
    func couldNotStart(_ linkID: ChangeAppLink.ID, reason: String) {
        update(linkID) { link in
            link.phase = .failed
            link.runProblem = reason
            link.finishedAt = now()
        }
    }

    /// `report_app_change`: the change is on the branch, or failed there.
    /// False when the change isn't one Atlas started.
    @discardableResult
    func report(_ report: ChangeAppReport, linkID: ChangeAppLink.ID) -> Bool {
        guard link(linkID) != nil else { return false }
        update(linkID) { link in
            link.report = report
            link.phase = report.status == .changed ? .changed : .failed
            link.finishedAt = report.reportedAt
        }
        return true
    }

    /// A Claude Code run ended: a Change the App… run that never reported
    /// failed (or was stopped) on its branch.
    func runEnded(_ run: ClaudeCodeRun) {
        guard case let .changeApp(linkID) = run.purpose, let link = link(linkID), link.runID == run.id, link.phase == .running else { return }
        update(linkID) { link in
            link.finishedAt = run.endedAt ?? now()
            switch run.phase {
            case .stopped:
                link.phase = .stopped
            case let .failed(failure):
                link.phase = .failed
                link.runProblem = failure.title
                link.runProblemDetail = failure.detail
            default:
                link.phase = .failed
                link.runProblem = String(
                    localized: "Claude Code ended without saying what changed.", comment: "kind:error · Change the App… run ended without a report"
                )
            }
        }
    }

    /// The diff was closed: Atlas waits for a build with the change.
    func followBuild(_ linkID: ChangeAppLink.ID) {
        update(linkID) { link in
            guard link.phase == .changed else { return }
            link.phase = .waitingForBuild
        }
    }

    /// A build uploaded after the change arrived.
    func buildArrived(_ build: ChangeAppLink.Build, for linkID: ChangeAppLink.ID) {
        update(linkID) { link in
            guard link.phase == .waitingForBuild else { return }
            link.build = build
            link.phase = .buildReady
        }
    }

    /// Looks through `builds` of `version` for each change waiting in the
    /// app; true when one arrived.
    @discardableResult
    func match(builds: [ReleaseBuild], version: String, appID: StoreApp.ID) -> Bool {
        var arrived = false
        for link in waiting(appID: appID) {
            guard let finished = link.finishedAt, let build = ChangeAppBuildMatch.build(in: builds, after: finished) else { continue }
            buildArrived(ChangeAppLink.Build(number: build.number, uploaded: build.uploaded, version: version), for: link.id)
            arrived = true
        }
        return arrived
    }

    /// Kept for DEBUG scenes and tests: puts a change in as it is.
    func insert(_ link: ChangeAppLink) {
        links.removeAll { $0.id == link.id }
        links.append(link)
        changed()
    }

    private func update(_ id: ChangeAppLink.ID, _ change: (inout ChangeAppLink) -> Void) {
        guard let index = links.firstIndex(where: { $0.id == id }) else { return }
        change(&links[index])
        changed()
    }

    // MARK: - File

    private func changed() {
        guard let directory else { return }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try? encoder.encode(links).write(to: Self.file(in: directory), options: .atomic)
    }

    private static func file(in directory: URL) -> URL {
        directory.appending(path: "changes.json")
    }
}
