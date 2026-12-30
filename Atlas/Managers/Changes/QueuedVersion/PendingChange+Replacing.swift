//
//  PendingChange+Replacing.swift
//  Atlas
//

import Foundation

extension PendingChange {
    /// The change with each key of `replacements` replaced by its value
    /// wherever it names something of a queued version: its id, its writes,
    /// its conflict check, an assistant's version of it and its row.
    func replacing(_ replacements: [String: String]) -> PendingChange {
        func text(_ text: String) -> String {
            replacements.reduce(text) { $0.replacingOccurrences(of: $1.key, with: $1.value) }
        }
        func requests(_ requests: [PushRequest]) -> [PushRequest] {
            requests.map { request in replacements.reduce(request) { $0.replacing($1.key, with: $1.value) } }
        }
        var change = self
        change.id = text(id)
        change.requests = requests(self.requests)
        change.restoreRequests = requests(restoreRequests)
        change.conflictCheck?.path = text(conflictCheck?.path ?? "")
        if let alternative {
            change.alternative?.requests = requests(alternative.requests)
            change.alternative?.restoreRequests = requests(alternative.restoreRequests)
        }
        if let creation {
            change.creation?.fields = creation.fields.map { field in
                var field = field
                field.id = text(field.id)
                return field
            }
        }
        return change
    }
}
