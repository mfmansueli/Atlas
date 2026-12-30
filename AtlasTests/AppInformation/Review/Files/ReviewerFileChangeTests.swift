//
//  ReviewerFileChangeTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Files for the reviewer as changes: one per file added or removed, and the
/// rows App Review shows from them.
@Suite("Reviewer files · changes")
struct ReviewerFileChangeTests {
    private typealias Support = AppInformationTestSupport
    private let builder = AppInformationTestSupport.builder
    private let license = ReviewerFile(id: "a1", fileName: "license.pdf", fileSize: 1_200_000)
    private let demo = ChosenReviewerFile(id: "F1", fileName: "demo.mp4", fileSize: 24_000_000, checksum: "abc", path: "/tmp/F1.mp4")

    @Test func anAddedFileNamesTheVersionNotItsContact() throws {
        let change = try #require(builder.addedFileChange(demo))
        #expect(change.id == "appInformation.\(Support.appID).appReview.v14.addFile.F1")
        #expect(change.title.hasPrefix("File for the reviewer"))
        #expect(change.newValue.hasPrefix("demo.mp4 · "))
        #expect(change.blockedReason == nil)
        let push = try #require(change.requests.first.flatMap(ReviewerFilePush.init))
        #expect(push == ReviewerFilePush(versionID: "v14", fileName: "demo.mp4", fileSize: 24_000_000, path: "/tmp/F1.mp4", checksum: "abc"))
        #expect(AppInformationChangeBuilder.isReviewerFile(change))
    }

    @Test func aRemovedFileIsOneDelete() {
        let change = builder.removedFileChange(license)
        #expect(change.requests == [PushRequest(method: .delete, path: "/v1/appStoreReviewAttachments/a1", body: nil)])
        #expect(change.oldValue.hasPrefix("license.pdf"))
        #expect(AppInformationChangeBuilder.isReviewerFile(change))
        #expect(!AppInformationChangeBuilder.isReviewerFile(PendingChange(
            id: "x", appID: "a", section: .appInformation, group: "", title: "", oldValue: "", newValue: "",
            requests: [PushRequest(method: .patch, path: "/v1/appStoreReviewDetails/review-1", body: nil)]
        )))
    }

    @Test func withoutAVersionThereIsNothingToAddTo() {
        var ids = Support.ids
        ids.versionID = nil
        #expect(AppInformationChangeBuilder(appID: Support.appID, ids: ids, versionString: nil).addedFileChange(demo) == nil)
    }

    @Test func theRowsAreAppStoreConnectsThenWhatWaits() throws {
        let old = ReviewerFile(id: "a2", fileName: "old.mp4", fileSize: nil)
        let added = try #require(builder.addedFileChange(demo))
        let rows = builder.reviewerFileItems([license, old], with: [added, builder.removedFileChange(old)])
        #expect(rows == [
            .onApple(license), .leaving(old),
            .waiting(changeID: added.id, push: ReviewerFilePush(
                versionID: "v14", fileName: "demo.mp4", fileSize: 24_000_000, path: "/tmp/F1.mp4", checksum: "abc"
            )),
        ])
        #expect(rows.map(\.isPending) == [false, true, true])
        #expect(rows.map(\.isLeaving) == [false, true, false])
        #expect(rows[0].detail.hasSuffix("In App Store Connect"))
        #expect(rows[1].detail == "Removed when you push")
        #expect(rows[2].detail.hasSuffix("Not pushed"))
    }

    @Test func aFileAppleCouldntReadSaysWhatToDo() {
        var broken = license
        broken.state = .failed
        #expect(ReviewerFileItem.onApple(broken).hasFailed)
        #expect(ReviewerFileItem.onApple(broken).detail.contains("Remove it and add it again."))
        #expect(!ReviewerFileItem.leaving(broken).hasFailed)
    }
}
