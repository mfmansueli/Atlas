//
//  ReviewerFilesViewModelTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// App Review's files on the sample services: read with the contact, added
/// and removed as changes, and taken along when the next version starts.
@MainActor
@Suite("Reviewer files · view model")
struct ReviewerFilesViewModelTests {
    private let queue = ChangeQueue()
    private let app = StoreApp(id: DebugFixtures.AppID.lumen, name: "Lumen Journal", bundleID: "dev.example.lumen", sku: nil, primaryLocale: "en-US")
    private let root = FileManager.default.temporaryDirectory.appending(path: "ReviewerFilesViewModelTests-\(UUID().uuidString)")
    private let license = ReviewerFile(id: "a1", fileName: "license.pdf", fileSize: 1000)

    private func loaded(files: [ReviewerFile] = [], content: AppInformationContent? = nil) async -> AppInformationViewModel {
        var services = SampleAppInformationServices()
        services.lumenReviewerFiles = files
        services.lumenContent = content
        let model = AppInformationViewModel(app: app, services: services, queue: queue)
        model.reviewerFileFolder = ReviewerFileFolder(root: root.appending(path: "kept"))
        await model.load()
        await model.loadReviewerFiles()
        return model
    }

    private func source(_ name: String, _ text: String = "a demo") throws -> URL {
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let url = root.appending(path: name)
        try Data(text.utf8).write(to: url)
        return url
    }

    @Test func theFilesAreReadWithTheContact() async {
        let model = await loaded(files: [license])
        #expect(model.reviewerFiles == .loaded([license]))
        #expect(model.reviewerFileItems == [.onApple(license)])
        #expect(model.canAddReviewerFiles)
    }

    @Test func addingQueuesOneChangePerFileAndSaysWhatCantGo() async throws {
        defer { try? FileManager.default.removeItem(at: root) }
        let model = await loaded()
        try await model.addReviewerFiles([source("demo.mp4"), source("deck.key"), source("license.pdf", "a license")])
        #expect(model.reviewerFileItems.map(\.fileName).sorted() == ["demo.mp4", "license.pdf"])
        #expect(model.reviewerFileProblem == ReviewerFileProblem.otherType(fileName: "deck.key").localizedDescription)
        #expect(queue.changes.count == 2)
        #expect(!model.isAddingReviewerFiles)

        // The same bytes under another name wait already.
        try await model.addReviewerFiles([source("copy.mp4")])
        #expect(queue.changes.count == 2)
        #expect(model.reviewerFileProblem == ReviewerFileProblem.alreadyThere(fileName: "copy.mp4").localizedDescription)
    }

    @Test func removingAWaitingFileTakesItOutOfTheQueue() async throws {
        defer { try? FileManager.default.removeItem(at: root) }
        let model = await loaded()
        try await model.addReviewerFiles([source("demo.mp4")])
        try model.removeReviewerFile(#require(model.reviewerFileItems.first))
        #expect(queue.changes.isEmpty)
        #expect(model.reviewerFileItems.isEmpty)
    }

    @Test func removingOneAppStoreConnectHasWaitsForThePush() async throws {
        let model = await loaded(files: [license])
        try model.removeReviewerFile(#require(model.reviewerFileItems.first))
        #expect(model.reviewerFileItems == [.leaving(license)])
        #expect(queue.changes.first?.requests == [ReviewerFilePush.delete(id: "a1")])
        try model.keepReviewerFile(#require(model.reviewerFileItems.first))
        #expect(model.reviewerFileItems == [.onApple(license)])
        #expect(queue.changes.isEmpty)
    }

    /// App Store Connect keeps the files with the contact.
    @Test func withoutAContactNothingCanBeAddedUntilOneWaits() async throws {
        defer { try? FileManager.default.removeItem(at: root) }
        var content = SampleAppInformationContent.lumen(versionID: nil)
        content.ids.reviewDetailID = nil
        content.review = AppReviewValues()
        let model = await loaded(content: content)
        #expect(model.reviewerFiles == .loaded([]))
        #expect(!model.canAddReviewerFiles)
        try await model.addReviewerFiles([source("demo.mp4")])
        #expect(queue.changes.isEmpty)

        for (field, value) in [
            (AppReviewField.firstName, "Ana"), (.lastName, "Ribeiro"), (.phone, "+39 011 555 0142"), (.email, "review@northpier.dev"),
        ] {
            model.setReviewText(value, for: field)
        }
        #expect(model.canAddReviewerFiles)
    }

    @Test func onlyFieldsWithSuggestionsHidesThemUntilOneWaits() async throws {
        let model = await loaded(files: [license])
        #expect(model.showsReviewerFiles)
        model.showsOnlySuggestedFields = true
        #expect(!model.showsReviewerFiles)
        try model.removeReviewerFile(#require(model.reviewerFileItems.first))
        #expect(model.showsReviewerFiles)
    }
}
#endif
