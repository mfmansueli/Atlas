//
//  EncryptionDocumentToolTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// An encryption document over MCP: sent to this launch's link, then named
/// in `propose_export_compliance`, which queues it with the declaration.
@MainActor
@Suite("Encryption document over MCP")
struct EncryptionDocumentToolTests {
    private static let appID = DebugFixtures.AppID.lumen
    private static let nonExempt: [String: JSONValue] = [
        "appId": "Lumen", "usesEncryption": true, "exempt": false, "containsProprietaryCryptography": false,
        "containsThirdPartyCryptography": true, "availableOnFrenchStore": true,
    ]

    private let changes = ChangeQueue()
    private let root = FileManager.default.temporaryDirectory.appending(path: "EncryptionDocumentToolTests-\(UUID().uuidString)")
    private var folder: ReviewerFileFolder { ReviewerFileFolder(root: root, takesAnyKind: true) }

    private func context(_ declarations: [ExportEncryptionDeclaration] = []) -> MCPToolContext {
        var services = SampleAppInformationServices()
        services.notes.setNotes(AppInformationNotes(), for: Self.appID)
        var content = SampleAppInformationContent.lumen(versionID: nil)
        content.export.declarations = declarations
        services.lumenContent = content
        return MCPToolContext(workspace: MCPTestFixtures.workspace(changes: changes, appInformation: services), clientName: "Claude Code")
    }

    private func declaration(document: EncryptionDocument? = nil) -> ExportEncryptionDeclaration {
        ExportEncryptionDeclaration(id: "decl-1", state: "IN_REVIEW", answers: AppInformationDebugScenes.declaredAnswers, document: document)
    }

    /// A file as the link keeps it.
    private func sent() throws -> ChosenReviewerFile {
        let file = try folder.keep(Data("a declaration".utf8), fileName: "anssi.pdf", appID: Self.appID)
        EncryptionDocumentUploads.shared.add(file, appID: Self.appID)
        return file
    }

    private func upload(_ data: Data, path: String, method: String = "POST", uploads: EncryptionDocumentUploads) async -> HTTPResponse {
        let controller = MCPTestFixtures.controller()
        controller.workspace = MCPTestFixtures.workspace()
        let request = HTTPRequest(method: method, target: path, headers: ["Host": "127.0.0.1:47321"], body: data)
        return await controller.receiveEncryptionDocumentUpload(request, uploads: uploads, folder: folder)
    }

    @Test func theLinkKeepsTheFile() async throws {
        defer { try? FileManager.default.removeItem(at: root) }
        let uploads = EncryptionDocumentUploads(token: "secret")
        let link = "/encryption-document/secret/\(Self.appID)"
        let response = await upload(Data("bytes".utf8), path: "\(link)?name=..%2F..%2Fccats.pdf", uploads: uploads)
        #expect(response.status == 200)
        let id = try #require(MCPTestFixtures.json(response)["fileId"]?.stringValue)
        let file = try #require(uploads.file(id: id, appID: Self.appID))
        #expect(file.fileName == "ccats.pdf", "A name, never a path")
        #expect(file.path.hasPrefix(root.path(percentEncoded: false)))
        #expect(uploads.file(id: id, appID: "0450000003") == nil)

        #expect(await upload(Data("bytes".utf8), path: "/encryption-document/other/\(Self.appID)?name=a.pdf", uploads: uploads).status == 404)
        #expect(await upload(Data("bytes".utf8), path: link, uploads: uploads).status == 400)
        #expect(await upload(Data(), path: "\(link)?name=a.pdf", uploads: uploads).status == 400)
        #expect(await upload(Data(), path: link, method: "GET", uploads: uploads).status == 405)
    }

    @Test func itGoesWithTheNewDeclaration() async throws {
        defer { try? FileManager.default.removeItem(at: root) }
        let file = try sent()
        var arguments = Self.nonExempt
        arguments["appDescription"] = "End-to-end encrypted sync with libsodium."
        arguments["document"] = .string(file.id)
        let result = try await ProposeExportComplianceTool().call(MCPToolArguments(arguments), in: context()).result
        #expect(result["status"] == "queued")
        #expect(result["document"] == true)
        let declaration = try #require(changes.changes.first { $0.id.hasSuffix("declaration") })
        #expect(declaration.requests.compactMap(EncryptionDocumentPush.init).first?.file == file)
        #expect(declaration.requests.last?.path == EncryptionDocumentPush.collectionPath)

        // The same answers again keep the file.
        arguments["document"] = nil
        arguments["appDescription"] = "End-to-end encrypted sync with libsodium and XChaCha20."
        _ = try await ProposeExportComplianceTool().call(MCPToolArguments(arguments), in: context())
        let again = changes.change(id: declaration.id)?.requests.compactMap(EncryptionDocumentPush.init)
        #expect(again?.first?.file == file)
    }

    @Test func aDeclarationAtAppleGetsItAlone() async throws {
        defer { try? FileManager.default.removeItem(at: root) }
        var arguments = Self.nonExempt
        arguments["document"] = try .string(sent().id)
        let result = try await ProposeExportComplianceTool().call(MCPToolArguments(arguments), in: context([declaration()])).result
        #expect(result["status"] == "queued")
        let document = try #require(changes.changes.first { $0.requests.first?.path == EncryptionDocumentPush.collectionPath })
        #expect(document.requests.compactMap(EncryptionDocumentPush.init).first?.declarationID == "decl-1")
    }

    @Test func whatCantTakeOneIsRefused() async throws {
        defer { try? FileManager.default.removeItem(at: root) }
        let id = try JSONValue.string(sent().id)
        let exempt: [String: JSONValue] = ["appId": "Lumen", "usesEncryption": true, "exempt": true, "document": id]
        #expect(try await ProposeExportComplianceTool().call(MCPToolArguments(exempt), in: context()).result["status"] == "refused")

        var second = Self.nonExempt
        second["document"] = id
        let has = declaration(document: EncryptionDocument(id: "doc-1", fileName: "old.pdf", fileSize: 10, state: "COMPLETE"))
        let refused = try await ProposeExportComplianceTool().call(MCPToolArguments(second), in: context([has])).result
        #expect(refused["status"] == "refused")
        #expect(refused["reason"]?.stringValue?.contains("old.pdf") == false, "The name isn't the assistant's")

        second["document"] = "nope"
        await #expect(throws: (any Error).self) { try await ProposeExportComplianceTool().call(MCPToolArguments(second), in: context()) }
        #expect(changes.changes.isEmpty)
    }

    @Test func readingSaysWhereItIsAndWhatsMissing() async throws {
        let file = EncryptionDocument(id: "doc-1", fileName: "private name.pdf", fileSize: 10, state: "FAILED")
        var services = SampleAppInformationServices()
        services.notes.setNotes(AppInformationNotes(exportAnswers: AppInformationDebugScenes.declaredAnswers), for: Self.appID)
        var content = SampleAppInformationContent.lumen(versionID: nil)
        content.export.declarations = [declaration(document: file)]
        services.lumenContent = content
        let context = MCPToolContext(workspace: MCPTestFixtures.workspace(changes: changes, appInformation: services), clientName: "Claude Code")
        let result = try await GetExportComplianceTool().call(MCPToolArguments(["appId": "Lumen"]), in: context).result
        #expect(result["declaration"]?["state"] == "In review")
        #expect(result["declaration"]?["document"] == "failed")
        #expect(result["declaration"]?["documentsAppleAsksFor"] == ["frenchDeclaration"])
        #expect(result["declaration"]?["next"]?.stringValue?.isEmpty == false)
        #expect(result["documentUploadURL"]?.stringValue?.contains("/encryption-document/") == true)
        #expect(!result.jsonString().contains("private name"))

        let information = try await GetAppInformationTool().call(MCPToolArguments(["appId": "Lumen"]), in: context).result
        #expect(information["encryptionDeclaration"]?["document"] == "failed")
    }

    /// A document the person chose shows only that it waits.
    @Test func thePersonsFileIsntNamed() {
        let file = ChosenReviewerFile(id: "f1", fileName: "private name.pdf", fileSize: 10, checksum: "", path: "/tmp/f1.pdf")
        let change = AppInformationTestSupport.builder.declarationDocumentChange(file, to: declaration())
        let json = MCPQueuedChangeJSON.json(change, source: .assistant(client: "Claude Code"))
        #expect(!json.jsonString().contains("private name"))
        #expect(json["hidden"] == .string(MCPReviewerFiles.hiddenNote))
    }
}
#endif
