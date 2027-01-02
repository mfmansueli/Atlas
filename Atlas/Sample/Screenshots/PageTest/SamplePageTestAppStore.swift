//
//  SamplePageTestAppStore.swift
//  Atlas
//

import Foundation
import Synchronization

/// A made-up App Store Connect for Lumen's page test: it takes a new test
/// with its versions and files, starts it, stops it and uses a version, and
/// keeps all of it in the sample's folder. It needs no review, so a new
/// test starts right away. Never contacts App Store Connect.
final class SamplePageTestAppStore: PageTestRequesting, PushTransport, ScreenshotUploadTransport {
    private struct MediaSet: Sendable {
        var languageID: String
        var displayType: ScreenshotDisplayType
        var media: ProductPageMedia
    }

    private struct File: Sendable {
        var name: String
        var data = Data()
    }

    private struct State: Sendable {
        var test: PageTestAtApple?
        var sets: [String: MediaSet] = [:]
        var files: [String: File] = [:]
        var nextID = 1
        /// Apple refuses the version being prepared, once.
        var refusesNext: Bool

        mutating func makeID(_ prefix: String) -> String {
            defer { nextID += 1 }
            return "sample-\(prefix)-\(nextID)"
        }
    }

    private static let fileName = "test.json"
    /// Where the test and its files are kept; nil in memory.
    private let folder: URL?
    private let delay: Duration
    private let state: Mutex<State>

    /// `test` is what it starts with when the folder has none.
    init(_ test: PageTestAtApple? = SamplePageTestData.running(), folder: URL? = nil, delay: Duration = .milliseconds(12), refusesNext: Bool = false) {
        self.folder = folder
        self.delay = delay
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let saved = folder.flatMap { try? Data(contentsOf: $0.appending(path: Self.fileName)) }.flatMap { try? decoder.decode(PageTestAtApple.self, from: $0) }
        state = Mutex(State(test: saved ?? test, refusesNext: refusesNext))
    }

    var test: PageTestAtApple? { state.withLock(\.test) }

    /// Changes the test and keeps it.
    private func change(_ body: (inout PageTestAtApple) -> Void) {
        let changed = state.withLock { state -> PageTestAtApple? in
            guard var test = state.test else { return nil }
            body(&test)
            state.test = test
            return test
        }
        if let changed { save(changed) }
    }

    private func save(_ test: PageTestAtApple) {
        guard let folder else { return }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try? encoder.encode(test).write(to: folder.appending(path: Self.fileName), options: .atomic)
    }

    // MARK: - The test

    func productPageExperiments(appID _: StoreApp.ID) async throws -> [ProductPageExperiment] {
        try await Task.sleep(for: delay)
        return test.map { [$0.experiment] } ?? []
    }

    func createProductPageExperiment(appID _: StoreApp.ID, name: String, trafficProportion: Int) async throws -> ProductPageExperiment {
        try await Task.sleep(for: delay)
        let made = try state.withLock { state in
            if let test = state.test, !test.experiment.isFinished {
                throw AppStoreConnectError.rejected(statusCode: 409, code: "STATE_ERROR", detail: nil)
            }
            let test = PageTestAtApple(experiment: ProductPageExperiment(
                id: state.makeID("test"), name: name, platform: StorePageVersion.iOSPlatform, state: "PREPARE_FOR_SUBMISSION",
                trafficProportion: trafficProportion, reviewRequired: false
            ))
            state.test = test
            return test
        }
        save(made)
        return made.experiment
    }

    func createProductPageTreatment(experimentID _: String, name: String, iconName: String?) async throws -> ProductPageTreatment {
        try await Task.sleep(for: delay)
        let treatment = ProductPageTreatment(id: state.withLock { $0.makeID("version") }, name: name, iconName: iconName)
        change { $0.versions.append(PageTestVersionAtApple(treatment: treatment)) }
        return treatment
    }

    func createProductPageTreatmentLocalization(treatmentID: String, locale: String) async throws -> ProductPageTreatmentLocalization {
        try await Task.sleep(for: delay)
        let language = ProductPageTreatmentLocalization(id: state.withLock { $0.makeID("language") }, locale: locale)
        change { test in
            guard let index = test.versions.firstIndex(where: { $0.id == treatmentID }) else { return }
            test.versions[index].languages.append(language)
        }
        return language
    }

    func startProductPageExperiment(id _: String) async throws {
        try await Task.sleep(for: delay)
        change {
            $0.experiment.state = "APPROVED"
            $0.experiment.startDate = SamplePageTestData.today
        }
    }

    func stopProductPageExperiment(id _: String) async throws {
        try await Task.sleep(for: delay)
        change {
            $0.experiment.state = "STOPPED"
            $0.experiment.endDate = SamplePageTestData.today
        }
    }

    func deleteProductPageExperiment(id _: String) async throws {
        try await Task.sleep(for: delay)
        state.withLock { $0.test = nil }
        if let folder { try? FileManager.default.removeItem(at: folder.appending(path: Self.fileName)) }
    }

    /// The page first, then the version being prepared, as Atlas asks.
    func promoteProductPageTreatment(id: String, storeVersionID _: String) async throws {
        try await Task.sleep(for: delay)
        let refuses = state.withLock { state in
            guard state.refusesNext, state.test?.usedVersion != nil else { return false }
            state.refusesNext = false
            return true
        }
        if refuses { throw AppStoreConnectError.server(statusCode: 500, detail: nil) }
        change { test in
            guard let index = test.versions.firstIndex(where: { $0.id == id }) else { return }
            test.versions[index].treatment.promotedDate = SamplePageTestData.today
            test.experiment.state = "COMPLETED"
            test.experiment.endDate = SamplePageTestData.today
        }
    }

    // MARK: - Files

    func send(_ request: PushRequest) async throws -> AppStoreConnectResponse {
        try await Task.sleep(for: delay)
        let body = request.body.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
        let data = body?["data"] as? [String: Any]
        let parts = request.path.split(separator: "/").map(String.init)
        guard parts.count > 1 else { throw AppStoreConnectError.notFound(detail: request.path) }
        switch (request.method, parts[1]) {
        case (.post, "appScreenshotSets"), (.post, "appPreviewSets"):
            return response(id: makeSet(data, media: parts[1] == "appScreenshotSets" ? .screenshots : .appPreviews))
        case (.post, _):
            return reserve(data)
        case (.patch, _) where parts.contains("relationships"):
            put((body?["data"] as? [[String: Any]])?.compactMap { $0["id"] as? String } ?? [], inSet: parts[2])
            return response(id: nil)
        case (.patch, _):
            return response(id: parts.last)
        case (.delete, _):
            state.withLock { $0.files[parts.last ?? ""] = nil }
            return response(id: nil)
        }
    }

    /// A new version has no sets yet, and what's sent is ready at once.
    func fetch(_ path: String) async throws -> AppStoreConnectResponse {
        try await Task.sleep(for: delay)
        if path.contains("/appScreenshotSets") || path.contains("/appPreviewSets") {
            return AppStoreConnectResponse(data: Data(#"{"data":[]}"#.utf8))
        }
        let isReady = ["state": "COMPLETE"]
        let id = path.components(separatedBy: "?").first?.components(separatedBy: "/").last
        return response(id: id, attributes: ["assetDeliveryState": isReady, "videoDeliveryState": isReady])
    }

    func upload(_ operation: ScreenshotUploadOperation, data: Data, progress: @escaping @Sendable (Int64) -> Void) async throws {
        try await Task.sleep(for: delay)
        let id = operation.url.components(separatedBy: "/").last ?? ""
        state.withLock { $0.files[id]?.data.append(operation.slice(of: data)) }
        progress(Int64(operation.length))
    }

    private func makeSet(_ data: [String: Any]?, media: ProductPageMedia) -> String {
        let attributes = data?["attributes"] as? [String: Any]
        let kind = (attributes?["screenshotDisplayType"] ?? attributes?["previewType"]) as? String
        let owner = (data?["relationships"] as? [String: Any])?.values.first as? [String: Any]
        let set = MediaSet(
            languageID: (owner?["data"] as? [String: Any])?["id"] as? String ?? "",
            displayType: PageTestDevices.all.first { media.setKind($0) == kind } ?? .iPhone, media: media
        )
        return state.withLock { state in
            let id = state.makeID("set")
            state.sets[id] = set
            return id
        }
    }

    private func reserve(_ data: [String: Any]?) -> AppStoreConnectResponse {
        let attributes = data?["attributes"] as? [String: Any]
        let name = attributes?["fileName"] as? String ?? "", size = attributes?["fileSize"] as? Int ?? 0
        let id = state.withLock { state in
            let id = state.makeID("file")
            state.files[id] = File(name: name)
            return id
        }
        let operation: [String: Any] = ["method": "PUT", "url": "sample://upload/\(id)", "offset": 0, "length": size]
        return response(id: id, attributes: ["fileName": name, "uploadOperations": [operation]])
    }

    /// The set is done: in the app's first language the version's card shows
    /// it from the files, which stay on this Mac.
    private func put(_ ids: [String], inSet setID: String) {
        let (found, files) = state.withLock { state in (state.sets[setID], ids.compactMap { id in state.files[id].map { (id, $0) } }) }
        state.withLock { state in ids.forEach { state.files[$0] = nil } }
        guard let set = found, let test, let index = test.versions.firstIndex(where: { $0.languages.first?.id == set.languageID }),
              let locale = test.versions[index].languages.first?.locale else { return }
        switch set.media {
        case .screenshots:
            let shots = files.map { id, file in LiveScreenshot(id: id, fileName: file.name, imageURLTemplate: write(file.data, as: id)) }
            change { $0.versions[index].screenshotSets.append(LiveScreenshotSet(id: setID, locale: locale, displayType: set.displayType, screenshots: shots)) }
        case .appPreviews:
            change {
                $0.versions[index].previewSets.append(LiveAppPreviewSet(id: setID, locale: locale, displayType: set.displayType, previewCount: files.count))
            }
        }
    }

    /// Where the card reads it back; nil when it couldn't be written.
    private func write(_ data: Data, as id: String) -> String? {
        let folder = folder ?? URL.temporaryDirectory.appending(path: "AtlasSamplePageTest", directoryHint: .isDirectory)
        let file = folder.appending(path: "\(id).png")
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try data.write(to: file, options: .atomic)
            return file.absoluteString
        } catch {
            return nil
        }
    }

    private func response(id: String?, attributes: [String: Any] = [:]) -> AppStoreConnectResponse {
        let object: [String: Any] = id.map { ["data": ["type": "sample", "id": $0, "attributes": attributes]] } ?? [:]
        return AppStoreConnectResponse(data: (try? JSONSerialization.data(withJSONObject: object)) ?? Data("{}".utf8))
    }
}
