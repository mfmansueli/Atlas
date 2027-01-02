//
//  ProposeScreenshotFileTool.swift
//  Atlas
//

import Foundation

/// `propose_screenshot_file`: suggests a file for one place of a
/// language's set on a device, replacing the screenshot there or added
/// after the last one. The file comes from the upload link in
/// `get_screenshot_context` and is checked like one the person adds: one of
/// the device's sizes, upright or turned, PNG or JPEG without
/// transparency, never scaled, and on Apple Watch the size every other
/// language uses (`MCPWatchSizes`). Its text is read with Vision: a file
/// showing “free”, offers, other platforms, Apple's recognitions or
/// placeholder text is refused (`ScreenshotFileTextCheck`). It waits on
/// the Screenshots language page to be accepted or dismissed. Deleting and moving screenshots are
/// `propose_screenshot_removal`'s and `propose_screenshot_order`'s.
struct ProposeScreenshotFileTool: MCPTool {
    let definition = MCPToolDefinition(
        name: "propose_screenshot_file",
        title: "Propose a screenshot file",
        description: """
        Suggests a screenshot file for one language and device: it replaces the screenshot at position (from 1) or, \
        without position, goes after the last one (at most 10 per set). Send the PNG or JPEG first with curl -s \
        --data-binary @01.png -H 'Content-Type: image/png' '<get_screenshot_context's fileUploadURL>?name=01.png' and \
        pass the fileId it returns. The file must be one of the device's App Store sizes (get_screenshot_context's \
        fileSizes list them), upright or turned, without transparency: Atlas never scales a screenshot, and a wrong \
        size is refused with the sizes to use. Apple Watch screenshots must be one size in every language: a watch file of \
        another size than the other languages' is refused with the size to use. A file replacing a screenshot Atlas made from the template stops it \
        being redrawn when the template or caption changes. It waits on the Screenshots language page for the person \
        to accept or dismiss, then in Review & Push. Proposing the same place again replaces the waiting one. Positions \
        are as get_screenshot_context lists the set with the same locale and displayType. To delete screenshots use \
        propose_screenshot_removal, and to change their order propose_screenshot_order. Its text is read too: a \
        screenshot showing “free”, trial lengths, discounts, other platforms or their stores, Apple’s awards (Editors’ \
        Choice, App of the Day) or placeholder text is refused with what it shows (App Review Guidelines 2.3.7, 2.3.10, \
        5.2.5); a price comes back as a note to check.
        """,
        inputSchema: MCPToolDefinition.schema(
            MCPToolDefinition.withLayers([
                "appId": MCPToolDefinition.string("The app's Apple ID, bundle ID, SKU or name, from list_apps."),
                "locale": MCPToolDefinition.string("The language, e.g. de-DE."),
                "displayType": MCPToolDefinition.string("One of get_screenshot_context's devices: iphone, iphone_duo, ipad, mac, watch or vision_pro."),
                "position": ["type": "integer", "description": "The screenshot it replaces, from 1. Leave it out to add it after the last one."],
                "fileId": MCPToolDefinition.string("The fileId the upload link returned."),
                "reason": MCPToolDefinition.why("Why, for the person to read before accepting."),
            ]),
            required: ["appId", "locale", "displayType", "fileId", "reason"]
        ),
        proposalKind: .screenshots
    )

    var uploads: ScreenshotHandUploads = .shared
    /// Reads the text in the file; tests pass canned lines.
    var readText: ScreenshotFileTextCheck.Reader = ScreenshotFileTextCheck.visionReader

    func call(_ arguments: MCPToolArguments, in context: MCPToolContext) async throws -> MCPToolOutcome {
        var draft = try await MCPScreenshotsDraft.load(app: arguments.string("appId"), in: context.workspace)
        let locale = try draft.locale(arguments.string("locale"))
        let displayValue = try arguments.string("displayType")
        let display = try MCPScreenshotHandSet.displayType(displayValue)
        let position = try arguments.optionalInt("position")
        let target = "\(draft.app.name) · \(locale.code) · \(display.shortTitle)" + (position.map { " · \($0)" } ?? "")
        if let refusal = await MCPScreenshotDevices.load(for: draft, in: context.workspace).refusal(for: display) {
            return .refused(refusal, target: target)
        }
        if let position, !(1...ScreenshotHandSet.capacity).contains(position) {
            return .refused(String(localized: "position is from 1 to \(ScreenshotHandSet.capacity), or left out to add it at the end."), target: target)
        }
        let fileID = try arguments.string("fileId").trimmingCharacters(in: .whitespacesAndNewlines)
        guard let upload = uploads.upload(id: fileID, appID: draft.app.id) else {
            return .refused(String(localized: """
            No upload “\(fileID)” for \(draft.app.name) in this launch. Send the file to get_screenshot_context’s fileUploadURL \
            first and pass the fileId it returns.
            """), target: target)
        }
        var watch = WatchSizeRule.InUse.none
        if DeviceSpec.Device(displayType: display, keeping: .iPhone).spec.sameSizeInEveryLanguage {
            // Offline, the sets Atlas keeps still say the size.
            let live = await (try? MCPScreenshotHandSet.live(for: draft.app, services: draft.services, in: context.workspace)) ?? LiveScreenshots()
            watch = MCPWatchSizes.inUse(document: draft.document, live: live, locale: locale.code, replacing: position.map { $0 - 1 })
        }
        if let problem = Self.problem(upload, on: display, watch: watch) {
            return .refused(problem, target: target)
        }
        let findings = await textFindings(
            upload, appID: draft.app.id, appName: draft.app.name, language: locale.code, files: draft.services.handFiles
        )
        if let refusal = ScreenshotFileTextCheck.refusal(for: findings) {
            return .refused(refusal, target: target)
        }
        var file = upload.file
        file.proposedBy = context.clientName
        let proposal = try ScreenshotHandProposal(
            id: ProposeTemplateTool.newID(), client: context.clientName, receivedAt: .now, locale: locale.code, displayType: display,
            position: position.map { $0 - 1 }, file: file, reason: arguments.string("reason"), layers: arguments.layers()
        )
        var proposals = (draft.document.handProposals ?? []).filter { old in
            !(old.isWaiting && old.locale == proposal.locale && old.displayType == display && old.position == proposal.position)
        }
        proposals.append(proposal)
        draft.document.handProposals = proposals
        try await draft.save()
        uploads.remove(id: fileID)
        var result: [String: JSONValue] = [
            "status": "queued",
            "proposalId": .string(proposal.id),
            "showsIn": .string("Screenshots → \(locale.name) → \(display.title), to accept or dismiss, then Review & Push"),
            "next": "The person accepts or dismisses it; pushing uploads it. Never push it yourself.",
        ]
        if let note = ScreenshotFileTextCheck.note(for: findings) { result["check"] = .string(note) }
        return MCPToolOutcome(result: .object(result), isError: false, logLines: [.init(target: target, outcome: .proposed)])
    }

    /// What App Review rejects in the text Vision reads in the file
    /// (`ScreenshotTextRules`); none when it can't be read.
    private func textFindings(
        _ upload: ScreenshotHandUploads.Upload, appID: StoreApp.ID, appName: String, language: String, files: ScreenshotHandFilesFolder
    ) async -> [ScreenshotTextFinding] {
        guard let image = files.image(for: upload.file, appID: appID, pixelWidth: ScreenshotFileTextCheck.readingWidth),
              let lines = await readText(image, language) else { return [] }
        return ScreenshotTextRules.findings(in: lines, appName: appName)
    }

    /// Why the file can't go into the device's set; nil when it fits. On
    /// Apple Watch, `watch` holds the sizes the languages use.
    static func problem(
        _ upload: ScreenshotHandUploads.Upload, on display: ScreenshotDisplayType, watch: WatchSizeRule.InUse = .none
    ) -> String? {
        let size = upload.file.pixelSize
        guard ScreenshotHandSizes.accepts(size, on: display) else {
            return String(localized: """
            \(size.title) isn’t an \(display.title) size. Use \(ScreenshotHandSizes.all(on: display)), upright or turned. Atlas \
            never scales a screenshot: App Review rejects stretched ones.
            """)
        }
        if upload.hasTransparency {
            return String(localized: "The file has transparency, which App Store Connect refuses. Save it without an alpha channel and send it again.")
        }
        let watchRule = DeviceSpec.Device(displayType: display, keeping: .iPhone).spec.sameSizeInEveryLanguage
        if watchRule, case let .mismatch(uses, inOthers) = WatchSizeRule.check(size, inUse: watch) {
            return WatchSizeRule.problem(uses: uses, inOtherLanguages: inOthers)
                + " " + String(localized: "Send a \(uses.title) file.", comment: "kind:error · how to fix an Apple Watch file of another size")
        }
        return nil
    }
}
