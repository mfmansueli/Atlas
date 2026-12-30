//
//  AppleReviewWriter.swift
//  Atlas
//

import Foundation
import Observation

/// Apple's model on an app's reviews (README-DS §27.1): a suggested reply
/// for each of the newest that need one, and what people write about. It
/// only drafts: every text waits under its review, purple, until the
/// person reads it and sends it. It writes nothing until the person chose
/// "Apple, on this Mac" or turned it on beside their assistant, and never
/// takes an assistant's place: a review with a suggestion, or groups an
/// assistant sent, stay as they are.
@MainActor
@Observable
final class AppleReviewWriter {
    static let shared = AppleReviewWriter()

    /// Why a review got no reply from it.
    enum Skip: Hashable, Sendable {
        /// Apple's model doesn't write in the review's language.
        case language
        /// It wouldn't write one, or what it wrote broke a rule.
        case refused
    }

    /// At most this many replies in one pass, newest reviews first.
    static let batch = 10
    /// How many of the newest reviews it reads for the groups, and how few
    /// make any worth it.
    static let groupedReviews = 24
    static let fewestForGroups = 4

    @ObservationIgnored let center: AppleModelCenter
    @ObservationIgnored let autoReply: AutoReplyCenter
    @ObservationIgnored var now: () -> Date = { .now }
    /// The review each app's reply is being written for.
    private(set) var writing: [StoreApp.ID: AppReview.ID] = [:]
    private(set) var skipped: [AppReview.ID: Skip] = [:]
    @ObservationIgnored private var working: Set<StoreApp.ID> = []
    /// The reviews the groups were last made from, so the same ones aren't
    /// read again.
    @ObservationIgnored private var grouped: [StoreApp.ID: [AppReview.ID]] = [:]

    init(center: AppleModelCenter = .shared, autoReply: AutoReplyCenter = .shared) {
        self.center = center
        self.autoReply = autoReply
    }

    // MARK: - Reading

    /// What a review without a suggestion says instead of "No reply
    /// suggested yet."; nil when Apple's model has nothing to do with it.
    func line(for review: AppReview, appID: StoreApp.ID) -> String? {
        guard center.wantsReplies, review.needsReply else { return nil }
        if center.isWaitingForReplies {
            return String(localized: "Waiting for Apple’s model", comment: "kind:loading · a review whose reply Apple’s model will write")
        }
        guard center.state == .ready else { return nil }
        if writing[appID] == review.id {
            return String(localized: "Writing a reply on this Mac…", comment: "kind:loading · Apple’s model is at work on this review")
        }
        // Known without asking, so the row says so at once.
        if !center.writes(in: review.languageCode) || skipped[review.id] == .language {
            let language = ReviewLanguage.name(of: review.languageCode)
            return String(localized: "Apple’s model doesn’t write in \(language).", comment: "kind:description · a review left without a suggested reply")
        }
        if skipped[review.id] == .refused {
            return String(localized: "Apple’s model didn’t write this one.", comment: "kind:description · a review left without a suggested reply")
        }
        return nil
    }

    // MARK: - Writing

    /// Replies and groups for what's on this Mac, one app at a time, on Pro
    /// as every suggested reply. The background check only writes for
    /// reviews `since` a week ago; the page, for the newest.
    func write(app: StoreApp, store: ReviewsStore, since: Date? = nil) async {
        guard autoReply.isPro(), center.wantsReplies || center.wantsSummaries, working.insert(app.id).inserted else { return }
        defer { working.remove(app.id) }
        if center.writesReplies { await writeReplies(app: app, store: store, since: since) }
        if center.writesSummaries, !Task.isCancelled { await writeThemes(app: app, store: store) }
    }

    /// The newest reviews without a reply, a suggestion or a dismissed one.
    /// The ones Reply Automatically is still to write for are its own.
    func reviewsToWrite(app: StoreApp, store: ReviewsStore) -> [AppReview] {
        let archive = store.archive(for: app.id)
        let automatic = Set(autoReply.reviewsToWrite(for: app.id, reviews: archive).map(\.id))
        return archive.reviews.filter { review in
            review.needsReply && archive.suggestions[review.id] == nil && skipped[review.id] == nil && !automatic.contains(review.id)
                && center.writes(in: review.languageCode)
        }
    }

    private func writeReplies(app: StoreApp, store: ReviewsStore, since: Date?) async {
        let reviews = reviewsToWrite(app: app, store: store).filter { review in since.map { review.date >= $0 } ?? true }
        for review in reviews.prefix(Self.batch) {
            guard !Task.isCancelled, center.writesReplies else { return }
            guard let suggestion = await draft(for: review, app: app) else { continue }
            // Someone else may have answered or suggested meanwhile.
            let archive = store.archive(for: app.id)
            guard archive.suggestions[review.id] == nil, archive.review(id: review.id)?.hasReply == false else { continue }
            store.add([suggestion], for: app.id)
        }
    }

    /// One reply, checked like an assistant's: nil when the model can't
    /// write it, or what it wrote breaks a rule for replies.
    func draft(for review: AppReview, app: StoreApp) async -> ReviewReplySuggestion? {
        guard center.writes(in: review.languageCode) else {
            skipped[review.id] = .language
            return nil
        }
        writing[app.id] = review.id
        defer { if writing[app.id] == review.id { writing[app.id] = nil } }
        let rule = autoReply.rule(for: app.id)
        do {
            let answer = try await center.model.reply(to: review, app: app.name, rule: rule)
            let text = Self.signed(answer.text, by: rule.signature)
            guard Self.isUsable(text) else {
                skipped[review.id] = .refused
                return nil
            }
            skipped[review.id] = nil
            return ReviewReplySuggestion(
                reviewID: review.id, text: text, meaning: answer.meaning.trimmingCharacters(in: .whitespacesAndNewlines),
                source: AppleModelSource.client, date: now()
            )
        } catch AppleModelError.language {
            skipped[review.id] = .language
        } catch AppleModelError.refused {
            skipped[review.id] = .refused
        } catch {
            // Not ready, busy or cancelled: tried again on the next pass.
        }
        return nil
    }

    static func signed(_ text: String, by signature: String) -> String {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let signature = signature.trimmingCharacters(in: .whitespacesAndNewlines)
        return signature.isEmpty || text.isEmpty ? text : "\(text)\n— \(signature)"
    }

    /// Not empty, within Apple's limit, and inside App Review's rules for
    /// replies.
    static func isUsable(_ text: String) -> Bool {
        !text.isEmpty && text.count <= ReviewText.replyLimit && StoreTextGuidelineCheck.issues(in: text, for: .reviewReply).isEmpty
    }

    // MARK: - What people write about

    private func writeThemes(app: StoreApp, store: ReviewsStore) async {
        let archive = store.archive(for: app.id)
        // An assistant's groups say more: they stay.
        guard archive.themes.allSatisfy({ AppleModelSource.isSource($0.source) }) else { return }
        let reviews = Array(archive.reviews.filter { center.writes(in: $0.languageCode) }.prefix(Self.groupedReviews))
        guard reviews.count >= Self.fewestForGroups, grouped[app.id] != reviews.map(\.id),
              let drafts = try? await center.model.themes(in: reviews, app: app.name) else { return }
        grouped[app.id] = reviews.map(\.id)
        let themes = Self.themes(from: drafts, reviews: reviews)
        let current = store.archive(for: app.id).themes
        guard !themes.isEmpty, current.allSatisfy({ AppleModelSource.isSource($0.source) }) else { return }
        store.setThemes(themes, for: app.id)
    }

    /// The model's subjects as groups: only reviews it was given, at least
    /// two each, each review in one group. Every group shows its reviews:
    /// what to do about them needs an assistant or the person.
    static func themes(from drafts: [AppleThemeDraft], reviews: [AppReview]) -> [ReviewTheme] {
        var taken: Set<Int> = []
        var themes: [ReviewTheme] = []
        for draft in drafts {
            let title = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
            var indices: [Int] = []
            for index in draft.reviewIndices where reviews.indices.contains(index) && !taken.contains(index) && !indices.contains(index) {
                indices.append(index)
            }
            guard !title.isEmpty, indices.count > 1 else { continue }
            taken.formUnion(indices)
            themes.append(ReviewTheme(
                id: "apple-\(themes.count + 1)", title: title, note: draft.note.trimmingCharacters(in: .whitespacesAndNewlines),
                reviewIDs: indices.map { reviews[$0].id }, action: .showReviews, source: AppleModelSource.client
            ))
        }
        return themes
    }
}
