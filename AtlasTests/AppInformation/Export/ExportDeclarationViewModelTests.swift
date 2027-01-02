//
//  ExportDeclarationViewModelTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// The Export Compliance page with an assistant's encryption declaration
/// waiting in Review & Push: answering exempt or rejecting the evidence
/// takes it back with the build's answer. And App Compliance never
/// discards Pricing's change that puts China mainland on sale.
@MainActor
@Suite("Export Compliance declaration in the view model")
struct ExportDeclarationViewModelTests {
    private let queue = ChangeQueue()
    private let app = StoreApp(id: DebugFixtures.AppID.lumen, name: "Lumen Journal", bundleID: "dev.example.lumen", sku: nil, primaryLocale: "en-US")

    private func loaded() async -> AppInformationViewModel {
        let viewModel = AppInformationViewModel(app: app, services: SampleAppInformationServices(), queue: queue)
        await viewModel.load()
        return viewModel
    }

    /// The assistant's answers: not exempt, with a new declaration.
    private func queueAssistantsDeclaration(in vm: AppInformationViewModel) throws {
        let export = try #require(vm.content?.export)
        let answers = ExportComplianceAnswers(answers: [
            .usesEncryption: true, .isExempt: false, .proprietary: false, .thirdParty: true, .availableInFrance: true,
        ])
        let source = ChangeSource.assistant(client: "Claude Code")
        let encryption = try #require(vm.builder.encryptionChange(export, to: answers, source: source))
        let plan = try #require(EncryptionDeclarationPlan.plan(for: answers, appDescription: "Sync uses libsodium.", declarations: []))
        queue.upsert(encryption)
        try queue.upsert(#require(vm.builder.declarationChange(plan, export: export, source: source, dependsOn: encryption.id)))
        vm.notes.exportAnswers = answers
    }

    @Test func answeringExemptDiscardsTheDeclaration() async throws {
        let vm = await loaded()
        try queueAssistantsDeclaration(in: vm)
        #expect(vm.queuedDeclaration != nil)
        vm.setExportAnswer(true, for: .isExempt)
        #expect(vm.queuedDeclaration == nil)
    }

    private func file(_ name: String = "declaration.pdf") throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appending(path: "ExportDeclarationViewModelTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appending(path: name)
        try Data("a declaration".utf8).write(to: url)
        return url
    }

    private func answerNotExempt(_ vm: AppInformationViewModel) {
        for (question, answer) in [
            (ExportComplianceQuestion.usesEncryption, true), (.isExempt, false), (.proprietary, false), (.thirdParty, true), (.availableInFrance, true),
        ] {
            vm.setExportAnswer(answer, for: question)
        }
    }

    @Test func thePersonMakesOneWithItsDocument() async throws {
        let vm = await loaded()
        answerNotExempt(vm)
        #expect(vm.queuedDeclaration == nil, "Nothing to send without a text")
        #expect(vm.needsYouCount(on: .exportCompliance) == 1, "Every question is answered; the declaration isn't made")
        vm.setEncryptionDescription("Sync uses libsodium.")
        #expect(vm.queuedDeclaration?.isBlocked == false)
        let chosen = try file()
        defer { try? FileManager.default.removeItem(at: chosen.deletingLastPathComponent()) }
        await vm.addEncryptionDocument(chosen)
        #expect(vm.exportDeclaration?.waitingDocument?.fileName == "declaration.pdf")
        #expect(vm.needsYouCount(on: .exportCompliance) == 0)
        let paths = vm.queuedDeclaration?.requests.map(\.path)
        #expect(paths?.first == "/v1/appEncryptionDeclarations")
        #expect(paths?.last == "/v1/appEncryptionDeclarationDocuments", "After the declaration it belongs to")
        #expect(vm.queuedDeclaration?.creation?.fields.last?.newValue == "declaration.pdf")

        // Its text gone, the file waits for a new one.
        vm.setEncryptionDescription("")
        #expect(vm.queuedDeclaration?.isBlocked == true)
        #expect(vm.exportDeclaration?.waitingDocument != nil)
        vm.removeEncryptionDocument()
        #expect(vm.queuedDeclaration == nil)
    }

    @Test func theDeclarationFollowsTheAnswers() async {
        let vm = await loaded()
        answerNotExempt(vm)
        vm.setEncryptionDescription("Sync uses libsodium.")
        vm.setExportAnswer(false, for: .availableInFrance)
        let document = vm.queuedDeclaration.flatMap(AppInformationChangeBuilder.document)
        #expect(document?.attribute("availableOnFrenchStore")?.boolValue == false)
        #expect(vm.exportDeclaration?.queued?.description == "Sync uses libsodium.")
        vm.setExportAnswer(true, for: .isExempt)
        #expect(vm.queuedDeclaration == nil)
        #expect(vm.exportDeclaration == nil)
    }

    @Test func aFolderIsRefusedWithWhy() async throws {
        let vm = await loaded()
        answerNotExempt(vm)
        let chosen = try file()
        defer { try? FileManager.default.removeItem(at: chosen.deletingLastPathComponent()) }
        await vm.addEncryptionDocument(chosen.deletingLastPathComponent())
        #expect(vm.encryptionDocumentProblem != nil)
        #expect(vm.exportDeclaration?.waitingDocument == nil)
    }

    @Test func aDeclarationAtAppleGetsItsDocumentAlone() async throws {
        var services = SampleAppInformationServices()
        var content = SampleAppInformationContent.lumen(versionID: nil)
        content.export.declarations = [ExportEncryptionDeclaration(
            id: "decl-1", state: "IN_REVIEW", answers: AppInformationDebugScenes.declaredAnswers
        )]
        services.lumenContent = content
        services.notes.setNotes(AppInformationNotes(exportAnswers: AppInformationDebugScenes.declaredAnswers), for: app.id)
        let vm = AppInformationViewModel(app: app, services: services, queue: queue)
        await vm.load()
        let chosen = try file("any kind.xyz")
        defer { try? FileManager.default.removeItem(at: chosen.deletingLastPathComponent()) }
        await vm.addEncryptionDocument(chosen)
        let change = try #require(queue.change(id: vm.builder.declarationDocumentChangeID))
        #expect(change.requests.compactMap(EncryptionDocumentPush.init).map(\.declarationID) == ["decl-1"])
        #expect(change.restoreRequests.isEmpty)
        #expect(vm.exportDeclaration?.waitingDocument?.fileName == "any kind.xyz")
        vm.removeEncryptionDocument()
        #expect(queue.change(id: change.id) == nil)
    }

    @Test func rejectingTheEvidenceDiscardsBoth() async throws {
        let vm = await loaded()
        try queueAssistantsDeclaration(in: vm)
        vm.rejectExportEvidence()
        #expect(queue.change(id: vm.builder.encryptionChangeID) == nil)
        #expect(vm.queuedDeclaration == nil)
    }

    @Test func answeringChinasDeclarationsKeepsPricingsChangeThatSellsThere() async {
        let vm = await loaded()
        let id = vm.builder.stopSellingChangeID(ComplianceRegion.chinaMainland)
        let request = AppInformationChangeBuilder.patch("territoryAvailabilities", id: "lumen-availability-CHN", attributes: ["available": .bool(true)])
        queue.upsert(PendingChange(
            id: id, appID: app.id, section: .subscriptionPricing, group: "Pricing · Availability", title: "Availability · China mainland",
            oldValue: "Not available", newValue: "Available", requests: [request]
        ))
        vm.chooseChina(.no, for: .securityAssessment)
        #expect(queue.change(id: id) != nil)
        #expect(vm.icpChoice != .stopSelling)
        #expect(!vm.hasPendingChanges(on: .appCompliance))
    }
}
#endif
