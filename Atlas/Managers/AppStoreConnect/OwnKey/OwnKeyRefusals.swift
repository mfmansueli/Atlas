//
//  OwnKeyRefusals.swift
//  Atlas
//

import Foundation
import Observation

/// What Apple refused the person's own key (403), read or write, while
/// Atlas runs. Apple publishes no list of what an individual key loses, so
/// a page says "Needs a team key" only after Apple refused what it reads,
/// and works again as soon as Apple answers. A team key's refusals aren't
/// kept: they keep the message each page already has.
@MainActor
@Observable
final class OwnKeyRefusals {
    nonisolated static let shared = OwnKeyRefusals()

    /// Paths Apple refused to read, per key.
    private(set) var reads: [String: Set<String>] = [:]
    /// Sections whose write Apple refused, with the roles it takes, per key.
    private(set) var writes: [String: [AppWorkspaceSection: [AppleRole]]] = [:]

    nonisolated init() {}

    /// Notes Apple's answer to one request; only an own key's matter.
    nonisolated func note(statusCode: Int, method: String, url: URL, credentials: AppStoreConnectCredentials) {
        guard credentials.kind == .individual else { return }
        let path = url.path()
        let isRead = method == "GET"
        Task { @MainActor in
            note(isRefused: statusCode == 403, isAccepted: (200..<300).contains(statusCode), isRead: isRead, path: path, keyID: credentials.keyID)
        }
    }

    func note(isRefused: Bool, isAccepted: Bool, isRead: Bool, path: String, keyID: String) {
        guard isRefused || isAccepted else { return }
        if isRead {
            if isRefused {
                reads[keyID, default: []].insert(path)
            } else if reads[keyID]?.contains(path) == true {
                reads[keyID]?.remove(path)
            }
        } else if let section = AppWorkspaceSection.changed(byPath: path) {
            if isRefused {
                writes[keyID, default: [:]][section] = AppleRole.able(toSend: "PATCH", path: path)
            } else if writes[keyID]?[section] != nil {
                writes[keyID]?[section] = nil
            }
        }
    }

    /// Whether Apple refused what `section` reads first.
    func cannotRead(_ section: AppWorkspaceSection, appID: StoreApp.ID, keyID: String?) -> Bool {
        section.firstRead(appID: appID).map { cannotRead(path: $0, keyID: keyID) } ?? false
    }

    /// Whether Apple refused the read at `path`, for a page inside a
    /// section that reads on its own (App Tags).
    func cannotRead(path: String, keyID: String?) -> Bool {
        keyID.flatMap { reads[$0]?.contains(path) } ?? false
    }

    /// The roles a change of `section` takes, once Apple refused one; nil
    /// while it hasn't.
    func rolesToChange(_ section: AppWorkspaceSection, keyID: String?) -> [AppleRole]? {
        keyID.flatMap { writes[$0]?[section] }
    }

    /// Refresh asks Apple again: the person's role may have changed.
    func forget(keyID: String?) {
        guard let keyID else { return }
        reads[keyID] = nil
        writes[keyID] = nil
    }
}
