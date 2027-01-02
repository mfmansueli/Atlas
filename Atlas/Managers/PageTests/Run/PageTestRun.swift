//
//  PageTestRun.swift
//  Atlas
//

import Foundation
import Observation

/// Makes a page test at Apple from the draft on this Mac: the test, each
/// version with its icon, its page in every language, and the files on it,
/// sent as a custom product page's are. The first failure stops it and the
/// half-made test is deleted, so it isn't in the way of the next one; the
/// draft on this Mac stays. A test Apple has to review waits for the one
/// submission; one it doesn't starts.
@MainActor
@Observable
final class PageTestRun {
    private(set) var step: PageTestStep?
    private(set) var outcome: PageTestOutcome?
    /// What's been done of `total`: the test, each version, its languages
    /// and their sets.
    private(set) var done = 0
    private(set) var total = 0

    let calls: PageTestCalls
    @ObservationIgnored private let requests: any PageTestRequesting
    @ObservationIgnored private let transport: any PushTransport
    @ObservationIgnored private let readFile: (String) throws -> Data
    @ObservationIgnored private let pollInterval: Duration
    @ObservationIgnored private var task: Task<Void, Never>?

    init(
        requests: any PageTestRequesting, transport: any PushTransport, calls: PageTestCalls = PageTestCalls(),
        pollInterval: Duration = ProductPageScreenshotsPush.pollInterval,
        readFile: @escaping (String) throws -> Data = { try Data(contentsOf: URL(fileURLWithPath: $0)) }
    ) {
        self.requests = requests
        self.transport = transport
        self.calls = calls
        self.pollInterval = pollInterval
        self.readFile = readFile
    }

    var isRunning: Bool { task != nil && outcome == nil }

    var fraction: Double { total == 0 ? 0 : Double(done) / Double(total) }

    func start(_ draft: PageTestDraft, for app: StoreApp, languages: [String], onFinish: @escaping @MainActor (PageTestOutcome) async -> Void) {
        guard !isRunning else { return }
        outcome = nil
        done = 0
        total = draft.versions.reduce(1) { $0 + 1 + languages.count + $1.uploads(in: languages).count }
        task = Task { [weak self] in
            guard let self else { return }
            let result = await make(draft, for: app, languages: languages)
            step = nil
            outcome = result
            task = nil
            await onFinish(result)
        }
    }

    /// Stops after the call under way, and deletes what's been made.
    func cancel() {
        task?.cancel()
    }

    // MARK: - Steps

    func make(_ draft: PageTestDraft, for app: StoreApp, languages: [String]) async -> PageTestOutcome {
        let requests = requests
        let test: ProductPageExperiment
        do {
            step = .checking
            let tests = try await calls { try await requests.productPageExperiments(appID: app.id) }
            if let current = PageTestReader.current(among: tests), !current.isFinished {
                return .inProgress(name: current.name, state: current.stateTitle)
            }
            step = .creating
            test = try await calls {
                try await requests.createProductPageExperiment(appID: app.id, name: draft.name, trafficProportion: draft.trafficProportion)
            }
            done += 1
        } catch let error as AppStoreConnectError where error.isStateError {
            // A test the list didn't show.
            return .inProgress(name: nil, state: String(localized: "in progress"))
        } catch {
            return ended(by: error, saying: String(localized: "The test wasn’t made.", comment: "kind:error · page test"), then: nil)
        }
        return await fill(test, with: draft, for: app, languages: languages)
    }

    private func fill(_ test: ProductPageExperiment, with draft: PageTestDraft, for app: StoreApp, languages: [String]) async -> PageTestOutcome {
        for (index, version) in draft.versions.enumerated() {
            let title = PageTestDraft.title(at: index)
            do {
                try await add(version, titled: title, to: test, for: app, languages: languages)
            } catch {
                let problem = PageTestFailure.summary(of: error, version: title, language: languageUnderWay)
                let removal = await remove(test, named: draft.name)
                return ended(by: error, saying: problem, then: removal)
            }
        }
        step = .starting
        return await start(test, for: app)
    }

    private func add(
        _ version: PageTestVersionDraft, titled title: String, to test: ProductPageExperiment, for app: StoreApp, languages: [String]
    ) async throws {
        let requests = requests
        step = .creating
        let treatment = try await calls {
            try await requests.createProductPageTreatment(experimentID: test.id, name: title, iconName: version.icon?.name)
        }
        done += 1
        for locale in languages {
            try Task.checkCancellation()
            let language = Self.languageName(locale)
            step = .sending(version: title, language: language, detail: nil)
            let page = try await calls {
                try await requests.createProductPageTreatmentLocalization(treatmentID: treatment.id, locale: locale)
            }
            done += 1
            for set in version.uploads(in: [locale]) {
                try await send(set, of: title, in: language, to: page.id, treatmentID: treatment.id, app: app)
                done += 1
            }
        }
    }

    private func send(
        _ set: PageTestSet, of title: String, in language: String, to pageID: String, treatmentID: String, app: StoreApp
    ) async throws {
        let push = ProductPageScreenshotsPush(ProductPageScreenshotsPush.Content(
            appID: app.id, pageID: treatmentID, pageName: title, locale: set.locale ?? "", displayType: set.displayType, files: set.files,
            media: set.media, owner: .testVersion
        ))
        let rate = calls.rate
        // What a refused try already sent isn't sent again.
        try await calls {
            try await push.send(
                into: pageID, via: transport, readFile: readFile, sleep: calls.sleep,
                note: { rate.note($0) },
                progress: { self.step = .sending(version: title, language: language, detail: $0) },
                pollInterval: { self.pollInterval }
            )
        }
    }

    /// Starts a test Apple doesn't have to review. Read once everything is
    /// on it, which is what Apple looks at; one that can't be read counts
    /// as one that needs it.
    private func start(_ test: ProductPageExperiment, for app: StoreApp) async -> PageTestOutcome {
        let requests = requests
        let tests = try? await calls { try await requests.productPageExperiments(appID: app.id) }
        guard tests?.first(where: { $0.id == test.id })?.reviewRequired == false else { return .needsReview(testID: test.id) }
        do {
            try await calls { try await requests.startProductPageExperiment(id: test.id) }
            return .started(testID: test.id)
        } catch {
            return .notStarted(
                testID: test.id, AppleErrorCopy(String(localized: "The test is made but didn’t start.", comment: "kind:error · page test"), error: error)
            )
        }
    }

    /// Deletes the half-made test, also after a cancel; the sentence saying
    /// how that went.
    private func remove(_ test: ProductPageExperiment, named name: String) async -> String {
        step = .removingDraft
        let requests = requests, calls = calls
        return await Task {
            do {
                try await calls { try await requests.deleteProductPageExperiment(id: test.id) }
                return String(localized: "The unfinished draft was deleted.")
            } catch {
                return String(localized: "Delete the unfinished draft “\(name)” in App Store Connect before a new test.", comment: "kind:error · page test")
            }
        }.value
    }

    private func ended(by error: any Error, saying problem: String, then more: String?) -> PageTestOutcome {
        if error is CancellationError || (error as? URLError)?.code == .cancelled {
            let text = String(localized: "You stopped it.", comment: "kind:status · page test, while it was being sent")
            return .cancelled([text, more].compactMap(\.self).joined(separator: " "))
        }
        let copy = PageTestFailure.copy(problem, error: error)
        return .failed(AppleErrorCopy(
            summary: [copy.summary, more].compactMap(\.self).joined(separator: " "), details: copy.details, fixTopic: copy.fixTopic
        ))
    }

    private var languageUnderWay: String? {
        if case let .sending(_, language, _) = step { language } else { nil }
    }

    static func languageName(_ locale: String) -> String {
        StoreLocaleCatalog.locale(code: locale)?.name ?? locale
    }
}
