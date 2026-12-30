//
//  PushItem.swift
//  Atlas
//

import Foundation

/// One row of the push progress list: the change as it was when the push
/// started, and how far it got.
struct PushItem: Identifiable, Hashable, Sendable {
    var change: PendingChange {
        didSet { outline = PushStepOutline.outline(of: change.pushRequests) }
    }

    var status: PushItemStatus = .queued
    /// Requests already accepted, so a retry resumes after them instead of
    /// sending them twice.
    var sentRequestCount = 0
    /// Requests accepted out of order, after `sentRequestCount`: several of
    /// a change go at once (`PushRequestRun`), and one before them hasn't
    /// come back or was refused. Kept across a retry.
    private(set) var sentAhead: Set<Int> = []
    /// The ID App Store Connect gave a resource this change's `POST`
    /// created, for later requests that use `{createdID}`. Kept across a
    /// retry, like `sentRequestCount`.
    var createdID: String?
    /// Every resource this change's `POST`s created, by type, for later
    /// requests that use `{createdID:<type>}`. Kept across a retry.
    var createdIDs: [String: String] = [:]
    /// The name of a custom product page this change's create may have
    /// made: Apple failed on it (a 5xx or no answer), and the page wasn't
    /// there ready yet, or later writes failed. A retry that finds a page of
    /// this name goes on with it instead of refusing it as made by another
    /// push (`ProductPageCreate`). Kept across a retry, even after an edit.
    var mayHaveMadePage: String?
    /// The one-time code batches each offer code had (by its ID) before
    /// this change first posted one: a retry takes a batch like its own
    /// that wasn't there then for the one Apple made, instead of making
    /// another (`OfferCodeCodesCreate`). Kept across a retry, even after
    /// an edit.
    var oneTimeBatchesBefore: [String: Set<String>] = [:]
    /// The prices Apple scheduled for this change, by territory
    /// (`SubscriptionPriceOutcome`). Kept across a retry.
    var madePrices: [String: ScheduledSubscriptionPrice] = [:]
    /// Territories whose scheduled price was deleted for a new one that
    /// isn't in yet: a retry goes on with the new one. Kept across a retry,
    /// even after an edit.
    var takenPrices: Set<String> = []
    /// The ID a scheduled price got when it was put back, by territory: a
    /// retry deletes that one. Kept like `takenPrices`.
    var putBackPriceIDs: [String: String] = [:]
    /// How far a long step of a sending change got, e.g. "Prices · 40 of
    /// 175"; nil otherwise.
    var progressNote: String?
    /// What's still true of a done change, e.g. "Apple is processing it.":
    /// a file App Store Connect has and hasn't finished with.
    var doneNote: String?
    /// The change's steps, for its row when it's opened.
    private(set) var outline: [PushStepOutline]
    /// Where the countries or languages of a step stand, by the index of
    /// the step's first request.
    var parts: [Int: PushStepParts] = [:]

    init(change: PendingChange) {
        self.change = change
        outline = PushStepOutline.outline(of: change.pushRequests)
    }

    var id: PendingChange.ID { change.id }

    /// The change's own requests went through and its option's are being
    /// sent now, e.g. "Publishing…" after a declaration was saved.
    var isSendingOption: Bool {
        guard status == .sending, let option = change.option, option.isEffective else { return false }
        return sentRequestCount >= change.requests.count
    }

    /// App Store Connect took at least one of its requests.
    var hasSentAny: Bool { sentRequestCount > 0 || !sentAhead.isEmpty }

    /// App Store Connect took the request at `step`.
    func hasSent(_ step: Int) -> Bool {
        step < sentRequestCount || sentAhead.contains(step)
    }

    mutating func noteSent(_ step: Int) {
        guard !hasSent(step) else { return }
        sentAhead.insert(step)
        while sentAhead.remove(sentRequestCount) != nil {
            sentRequestCount += 1
        }
    }

    /// Goes on from where `earlier`, the same requests, stopped.
    mutating func resume(from earlier: PushItem) {
        sentRequestCount = earlier.sentRequestCount
        sentAhead = earlier.sentAhead
        createdID = earlier.createdID
        createdIDs = earlier.createdIDs
        madePrices = earlier.madePrices
        parts = earlier.parts
    }

    /// The change was edited since: nothing sent lines up any more.
    mutating func forgetProgress() {
        sentRequestCount = 0
        sentAhead = []
        createdID = nil
        createdIDs = [:]
        madePrices = [:]
        parts = [:]
    }
}
