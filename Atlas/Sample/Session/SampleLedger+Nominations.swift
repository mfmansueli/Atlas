//
//  SampleLedger+Nominations.swift
//  Atlas
//

import Foundation

/// The nominations made, changed and submitted in the sample. Kept as they
/// were when pushed: the change itself only has their request.
extension SampleLedger {
    func keepNomination(of change: PendingChange, from store: NominationsStore = .shared, day: Date = .now) {
        guard let (kind, id) = NominationChangeBuilder.parse(change.id) else { return }
        var nominations = record.nominations ?? SampleNominationsData.remote
        let pushedID = "sample-\(id)"
        let index = nominations.firstIndex { $0.id == id || $0.id == pushedID }
        switch kind {
        case .create:
            guard var draft = store.drafts(for: change.appID).first(where: { $0.id == id }) else { return }
            draft.id = pushedID
            draft.createdDate = day
            nominations.append(draft)
        case .update:
            if let index, let content = store.edit(for: change.appID, nominationID: id) {
                nominations[index].content = content
                nominations[index].lastModifiedDate = day
            }
        case .submit:
            if let index {
                nominations[index].state = .submitted
                nominations[index].submittedDate = day
            }
        case .archive:
            if let index { nominations[index].state = .archived }
        case .delete:
            if let index { nominations.remove(at: index) }
        }
        setNominations(nominations)
    }
}
