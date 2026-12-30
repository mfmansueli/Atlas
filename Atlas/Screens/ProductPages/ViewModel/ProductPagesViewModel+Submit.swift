//
//  ProductPagesViewModel+Submit.swift
//  Atlas
//

import Foundation

// Push and Submit… (board 54): a page's changes go through Review & Push
// first, then the page goes to App Review by itself. Only the person
// submits; an assistant can't. "Make the page visible when it's approved"
// is kept on this Mac and, once Apple approves the page, turning Visible on
// waits in Review & Push.
extension ProductPagesViewModel {
    // MARK: - What can go

    /// The version the Submit sheet lists: one in App Store Connect that
    /// can go to App Review. Changes waiting in Review & Push go first,
    /// from the sheet.
    func submittableVersion(of page: ProductPage) -> ProductPageVersion? {
        guard !page.isDraft, let version = page.editing, !version.id.isEmpty else { return nil }
        switch version.state {
        case .prepareForSubmission, .readyForReview, .rejected: return version
        case .waitingForReview, .inReview, .accepted, .approved, .replacedWithNewVersion: return nil
        }
    }

    /// The header's button: "Submit for Review…". A page (or a new version
    /// of it) App Store Connect doesn't have yet opens Review & Push first,
    /// and the Submit sheet after the push; nil while it's with App Review
    /// or approved and untouched.
    func primaryActionTitle(of page: ProductPage) -> String? {
        guard canChange, !isLocked(page) else { return nil }
        if submittableVersion(of: page) != nil { return String(localized: "Submit for Review…") }
        guard page.isDraft || pendingCount(of: page) > 0, canPushAndSubmit(page) else { return nil }
        return String(localized: "Submit for Review…")
    }

    /// The header's button pressed. Returns whether Review & Push should
    /// open: what App Store Connect doesn't have is made there, and the
    /// Submit sheet opens when that's done.
    func pushAndSubmit(_ page: ProductPage) -> Bool {
        if submittableVersion(of: page) != nil {
            openSubmitSheet(on: page)
            return false
        }
        guard page.isDraft || pendingCount(of: page) > 0 else { return false }
        submitsAfterPushPageName = page.name
        return true
    }

    /// A push finished: reads the pages again and, when Submit for Review…
    /// started it and the page is pushed, opens the Submit sheet.
    func didPush(failures: [String] = []) async {
        if failures.contains(where: AppStoreConnectError.isRoleRefusal(inText:)) { store.setKeyCannotChange(true, for: app.id) }
        await load(force: true)
        guard let name = submitsAfterPushPageName, let page = pages.first(where: { !$0.isDraft && $0.name == name }) else { return }
        guard submittableVersion(of: page) != nil, pendingCount(of: page) == 0 else {
            // Something of it didn't push: it stays in Review & Push.
            if pendingCount(of: page) == 0 { submitsAfterPushPageName = nil }
            return
        }
        submitsAfterPushPageName = nil
        selectedPageID = page.id
        openSubmitSheet(on: page)
    }

    /// The one Submit sheet, on this page's row.
    private func openSubmitSheet(on page: ProductPage) {
        openSubmit(.item(ReviewItem.id(.productPage, page.id)))
    }

    // MARK: - Cancel Submission

    /// Cancel Submission… shows while the page is with App Review.
    func canCancelSubmission(of page: ProductPage) -> Bool {
        guard canChange, !isOffline else { return false }
        return page.editing?.state == .waitingForReview || page.editing?.state == .inReview
    }

    /// Cancel Submission…: finds the review the page is in, and asks about
    /// everything in it.
    func cancelSubmission(of page: ProductPage) async {
        guard canCancelSubmission(of: page), let version = page.editing, !isFindingSubmission else { return }
        isFindingSubmission = true
        defer { isFindingSubmission = false }
        guard await askCancel(ReviewItemPart(kind: .productPage, resourceID: version.id)) else {
            show(String(localized: "Atlas didn’t find this page’s review. Refresh, then try again.", comment: "kind:toast"), undo: nil)
            return
        }
        ProductPageReviewSuggestionStore.shared.done(.cancelSubmission, appID: app.id, pageID: page.id)
    }

    // MARK: - App Review's answer

    /// What App Review did with the pages since the last read: a toast
    /// here and a notification (`AtlasNotifications.productPagesMoved`).
    /// A read in the background (`MainWindowBackground`) tells it first,
    /// and then there's nothing left to tell here.
    func tellReviewMoves(in snapshot: ProductPagesSnapshot) {
        let moves = store.followReview(of: snapshot.pages, for: app.id)
        let told = AtlasNotifications.productPagesMoved(moves, appName: app.name, appID: app.id)
        guard let first = told.first else { return }
        let text = told.count == 1 ? first : String(localized: "App Review moved \(told.count) custom product pages.")
        toast = ToastMessage(text: text)
    }

    // MARK: - Visible when approved

    /// Visible, chosen before the page is approved: kept on this Mac until
    /// Apple approves it, also through a rejection (the switch shows it).
    func setVisibleWhenApproved(_ isOn: Bool, page: ProductPage) {
        store.setVisibleWhenApproved(isOn, pageID: page.id, for: app.id)
    }

    /// Pages with Visible chosen before they were approved:
    /// once Apple approved the version, turning Visible on waits in Review &
    /// Push (it needs no review).
    func queueVisibleWhenApproved() {
        let flagged = store.archive(for: app.id).visibleWhenApproved
        guard !flagged.isEmpty, let snapshot else { return }
        var approved: [String] = []
        for page in snapshot.pages where flagged.contains(page.id) {
            if page.state.isApproved, page.nextVersion == nil {
                store.setVisibleWhenApproved(false, pageID: page.id, for: app.id)
                guard !page.isVisible, let change = builder.visibleChange(true, of: page, source: .you) else { continue }
                queue.upsert(change)
                approved.append(page.name)
            }
        }
        guard let first = approved.first else { return }
        let text = approved.count == 1
            ? String(localized: "Apple approved “\(first)”. Turning Visible on is in Review & Push, as you asked.")
            : String(localized: "Apple approved \(approved.count) pages. Turning Visible on is in Review & Push, as you asked.")
        toast = ToastMessage(text: text, actionTitle: String(localized: "Review & Push"))
    }

    /// Whether the page was submitted to be made visible once approved.
    func makesVisibleWhenApproved(_ page: ProductPage) -> Bool {
        store.archive(for: app.id).visibleWhenApproved.contains(page.id)
    }
}
