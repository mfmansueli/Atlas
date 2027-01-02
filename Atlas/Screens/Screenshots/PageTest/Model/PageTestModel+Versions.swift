//
//  PageTestModel+Versions.swift
//  Atlas
//

import Foundation

extension PageTestModel {
    /// The editor of a version, or of a new one.
    func editor(for id: UUID?) -> PageTestVersionEditor {
        let version = id.flatMap { id in draft.versions.first { $0.id == id } }
        return PageTestVersionEditor(
            version, title: version.map(draft.title(of:)) ?? PageTestDraft.title(at: draft.versions.count), appID: app.id,
            snapshot: snapshot ?? PageTestSnapshot(), files: services.files
        )
    }

    /// Add Version or Done: what the sheet changed is in the test.
    func put(_ version: PageTestVersionDraft) {
        if let index = draft.versions.firstIndex(where: { $0.id == version.id }) {
            draft.versions[index] = version
        } else if draft.takesAnother {
            draft.versions.append(version)
        }
        sheet = nil
        pruneFiles()
    }

    /// Remove, with Undo. The versions after it take its letter.
    func remove(_ version: PageTestVersionDraft) {
        let title = draft.title(of: version)
        undoneDraft = draft
        draft.versions.removeAll { $0.id == version.id }
        toast = ToastMessage(
            text: String(localized: "\(title) removed.", comment: "kind:toast · page test, the variable is “Version B”"), canUndo: true
        )
    }

    /// Use the Icon You Have: the version keeps its screenshots.
    func useOwnIcon(in version: PageTestVersionDraft) {
        guard let index = draft.versions.firstIndex(where: { $0.id == version.id }) else { return }
        draft.versions[index].icon = nil
    }
}
