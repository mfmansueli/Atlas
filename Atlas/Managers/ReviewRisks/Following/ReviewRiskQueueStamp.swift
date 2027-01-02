//
//  ReviewRiskQueueStamp.swift
//  Atlas
//

import CryptoKit
import Foundation

/// A short mark of everything on this Mac the App Review checks lay on top
/// of what they read: the app's changes in Review & Push and its App
/// Compliance answers. Kept with each report, so a report made before a
/// change is known to be out of date, also after Atlas was quit. The same
/// content gives the same mark, whatever its order and whenever it was made.
enum ReviewRiskQueueStamp {
    /// Whether the checks read `change`: a store text, App Information, or
    /// China mainland taken off sale, which Pricing queues too. Prices, App
    /// Tags, events and pages waiting to be pushed don't change a report.
    static func isRead(_ change: PendingChange) -> Bool {
        switch change.section {
        case .storePage: change.appTag == nil
        case .appInformation: true
        default: change.id == "\(AppAvailabilityChangeBuilder.idPrefix)\(change.appID).\(ComplianceRegion.chinaMainland)"
        }
    }

    @MainActor
    static func make(for appID: StoreApp.ID, changes: ChangeQueue, notes: any AppInformationNotesStore) -> String {
        make(changes: changes.changes(for: appID), compliance: notes.notes(for: appID).compliance)
    }

    static func make(changes: [PendingChange], compliance: ComplianceAnswers) -> String {
        var answers = compliance
        // A set is written in any order.
        answers.declared = []
        let content = Content(
            changes: changes.filter(isRead).map(Mark.init).sorted { $0.id < $1.id },
            compliance: answers,
            declared: compliance.declared.map(\.rawValue).sorted()
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        let data = (try? encoder.encode(content)) ?? Data()
        return SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    private struct Content: Encodable {
        var changes: [Mark]
        var compliance: ComplianceAnswers
        var declared: [String]
    }

    /// What of a change reaches the facts: its value and its writes, not
    /// who made it or when.
    private struct Mark: Encodable {
        var id: String
        var newValue: String
        var requests: [String]
        var fields: [PendingChangePart]?

        init(_ change: PendingChange) {
            id = change.id
            newValue = change.newValue
            requests = change.requests.map(Self.text)
            fields = change.creation?.fields
        }

        /// The request with its JSON keys in order: encoding it twice may
        /// not write them the same way.
        private static func text(_ request: PushRequest) -> String {
            let object = request.body.flatMap { try? JSONSerialization.jsonObject(with: $0) }
            let sorted = object.flatMap { try? JSONSerialization.data(withJSONObject: $0, options: .sortedKeys) } ?? request.body
            return "\(request.method.rawValue) \(request.path) \(sorted?.base64EncodedString() ?? "")"
        }
    }
}
