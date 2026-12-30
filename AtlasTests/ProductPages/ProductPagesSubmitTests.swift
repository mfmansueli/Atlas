//
//  ProductPagesSubmitTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Submit for Review… on a page: what App Store Connect doesn't have goes
/// through Review & Push first, then the one Submit sheet opens on the page
/// (board 107); Cancel Submission… finds the review it's in; Visible chosen
/// before Apple's answer; and the status banners.
@MainActor
@Suite("Custom Product Pages submit")
struct ProductPagesSubmitTests {
    typealias Sample = SampleProductPagesData
    typealias PageID = SampleProductPagesData.PageID

    /// Private diary pushed, its first version in `state`.
    private func pushedModel(
        _ state: ProductPageState, services: FakeProductPagesServices = FakeProductPagesServices(), store: ProductPagesStore = Sample.store()
    ) async -> ProductPagesViewModel {
        services.pushPrivateDiary(state)
        return await ProductPagesTestModel.make(services, store: store, queue: ChangeQueue())
    }

    @Test func aDraftIsPushedFirstThenSubmitForReviewOpens() async throws {
        let services = FakeProductPagesServices()
        let queue = ChangeQueue(changes: Sample.pendingChanges)
        let model = await ProductPagesTestModel.make(services, queue: queue)
        var opened: [SubmitIntent] = []
        model.openSubmit = { opened.append($0) }
        let draft = try ProductPagesTestModel.page(model, PageID.privateDiary)
        model.open(draft.id)
        #expect(model.primaryActionTitle(of: draft) == "Submit for Review…")
        #expect(model.submittableVersion(of: draft) == nil)
        #expect(model.pushAndSubmit(draft))
        #expect(model.submitsAfterPushPageName == "Private diary")
        #expect(opened.isEmpty)

        // Review & Push made it.
        queue.discard(id: model.builder.newPageChangeID(draftID: PageID.privateDiary))
        services.pushPrivateDiary(.prepareForSubmission)
        await model.didPush()
        #expect(opened == [.item(ReviewItem.id(.productPage, PageID.privateDiaryPushed))])
        #expect(model.selectedPageID == PageID.privateDiaryPushed)
        #expect(model.submitsAfterPushPageName == nil)
        let pushed = try ProductPagesTestModel.page(model, PageID.privateDiaryPushed)
        #expect(model.primaryActionTitle(of: pushed) == "Submit for Review…")
    }

    @Test func aPushTheKeyWasRefusedSaysTheKeyCantChangePages() async {
        let model = await ProductPagesTestModel.make()
        await model.didPush(failures: ["The server is busy.", "FORBIDDEN.REQUIRED_AGREEMENTS_MISSING_OR_EXPIRED — Sign it."])
        #expect(!model.keyCannotChange, "Neither is about the key")
        await model.didPush(failures: [AppStoreConnectError.forbidden(code: "FORBIDDEN_ERROR", detail: "No.").pushFailureText])
        #expect(model.keyCannotChange)
    }

    @Test func aPageInAppStoreConnectOpensTheSheetOnItsRow() async throws {
        let model = await pushedModel(.prepareForSubmission)
        var opened: [SubmitIntent] = []
        model.openSubmit = { opened.append($0) }
        let page = try ProductPagesTestModel.page(model, PageID.privateDiaryPushed)
        #expect(model.submittableVersion(of: page)?.id == "private-v1")
        #expect(!model.pushAndSubmit(page), "Its changes go first, from the sheet")
        #expect(opened == [.item(ReviewItem.id(.productPage, PageID.privateDiaryPushed))])
        #expect(model.submitsAfterPushPageName == nil)
    }

    @Test func aPageWithAppReviewFindsTheReviewItsIn() async throws {
        for state in [ProductPageState.waitingForReview, .inReview] {
            let model = await pushedModel(state)
            var asked: [ReviewItemPart] = []
            model.askCancel = {
                asked.append($0)
                return true
            }
            let page = try ProductPagesTestModel.page(model, PageID.privateDiaryPushed)
            #expect(model.canCancelSubmission(of: page))
            #expect(model.statusNote(of: page)?.action == .cancelSubmission)
            await model.cancelSubmission(of: page)
            #expect(asked == [ReviewItemPart(kind: .productPage, resourceID: "private-v1")])
            #expect(model.toast == nil)
        }
    }

    @Test func aReviewThatIsntFoundIsSaid() async throws {
        let model = await pushedModel(.waitingForReview)
        let page = try ProductPagesTestModel.page(model, PageID.privateDiaryPushed)
        await model.cancelSubmission(of: page)
        #expect(model.toast?.text == "Atlas didn’t find this page’s review. Refresh, then try again.")
        #expect(!model.isFindingSubmission)
    }

    /// The key can't change pages: the banner only says where it stands.
    @Test func withoutCancelTheWaitingBannerOnlySaysSo() async throws {
        let store = Sample.store()
        store.setKeyCannotChange(true, for: Sample.appID)
        let model = await pushedModel(.waitingForReview, store: store)
        let page = try ProductPagesTestModel.page(model, PageID.privateDiaryPushed)
        #expect(!model.canCancelSubmission(of: page))
        #expect(model.statusNote(of: page)?.action == nil)
        #expect(model.statusNote(of: page)?.message == "App Review usually answers in a day. The page is locked until then.")
    }

    @Test func visibleCanBeChosenWhileAppleLooksAtIt() async throws {
        let model = await pushedModel(.waitingForReview)
        let page = try ProductPagesTestModel.page(model, PageID.privateDiaryPushed)
        #expect(!model.makesVisibleWhenApproved(page))
        model.setVisibleWhenApproved(true, page: page)
        #expect(model.makesVisibleWhenApproved(page))
        #expect(model.statusNote(of: page)?.message.hasSuffix("Visible once approved, as you chose.") == true)
    }

    /// Once approved, turning Visible on waits in Review & Push, as asked.
    @Test func anApprovedPageThatShouldBeVisibleQueuesVisible() async throws {
        let store = Sample.store()
        store.setVisibleWhenApproved(true, pageID: PageID.privateDiaryPushed, for: Sample.appID)
        let services = FakeProductPagesServices()
        let model = await pushedModel(.approved, services: services, store: store)
        let page = try ProductPagesTestModel.page(model, PageID.privateDiaryPushed)
        #expect(model.edits(of: page).isVisible == true)
        #expect(!model.makesVisibleWhenApproved(page))
        #expect(model.toast?.text == "Apple approved “Private diary”. Turning Visible on is in Review & Push, as you asked.")
        #expect(model.toast?.actionTitle == "Review & Push")
    }

    /// The page is fixed and sent again: the choice still stands.
    @Test func aRejectedPageKeepsVisibleWhenApproved() async throws {
        let store = Sample.store()
        store.setVisibleWhenApproved(true, pageID: PageID.privateDiaryPushed, for: Sample.appID)
        let model = await pushedModel(.rejected, services: FakeProductPagesServices(), store: store)
        let page = try ProductPagesTestModel.page(model, PageID.privateDiaryPushed)
        #expect(model.makesVisibleWhenApproved(page))
        #expect(model.edits(of: page).isVisible == nil)
        #expect(model.primaryActionTitle(of: page) == "Submit for Review…")
    }

    @Test func theStatusBannersSayWhereEachPageStands() async throws {
        let model = await ProductPagesTestModel.make()
        let prompts = try ProductPagesTestModel.page(model, PageID.prompts)
        #expect(model.statusNote(of: prompts)?.title == "On the App Store, and visible.")
        #expect(model.statusNote(of: prompts)?.action == .edit)
        #expect(try model.statusNote(of: ProductPagesTestModel.page(model, PageID.therapists))?.title == "Approved, and hidden.")
        let year = try ProductPagesTestModel.page(model, PageID.year)
        #expect(model.statusNote(of: year)?.tone == .problem)
        #expect(model.statusNote(of: year)?.action == .openAppStoreConnect)
        #expect(try model.statusNote(of: ProductPagesTestModel.page(model, PageID.sleep))?.title == "In Review.")
        #expect(try model.statusNote(of: ProductPagesTestModel.page(model, PageID.privateDiary)) == nil)
        #expect(model.appStoreConnectURL.absoluteString == "https://appstoreconnect.apple.com/apps/\(Sample.appID)/distribution")

        // Edit… on an approved page prepares version 2 beside it.
        model.startNewVersion(of: prompts)
        #expect(model.isPreparingNewVersion(prompts))
        #expect(model.statusNote(of: prompts)?.title == "Version 1 stays on the App Store while you prepare version 2.")
    }
}
