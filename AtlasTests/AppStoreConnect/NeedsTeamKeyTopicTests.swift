//
//  NeedsTeamKeyTopicTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// The empty state a refused page shows, and the message for the Admin.
@Suite("Needs a team key")
struct NeedsTeamKeyTopicTests {
    @Test func subscriptionsSayWhatStillWorks() {
        let topic = NeedsTeamKeyTopic.subscriptions
        #expect(topic.title == "Subscriptions need a team key")
        #expect(topic.text.contains("still work"))
        #expect(topic.identifier == "needsTeamKey.subscriptions")
    }

    @Test(arguments: AppWorkspaceSection.allCases)
    func aPageSaysItsNameAndFits(section: AppWorkspaceSection) {
        let topic = NeedsTeamKeyTopic.page(section)
        #expect(topic.text.contains(section.toolbarTitle))
        #expect(topic.text.count <= 130, "\(topic.text)")
        #expect(topic.adminMessage.contains(section.toolbarTitle))
    }

    @Test func aPageOfAppInformationSaysItsOwnName() {
        let topic = NeedsTeamKeyTopic.appInformationPage(.appTags)
        #expect(topic.title == "This page needs a team key")
        #expect(topic.text == "Apple refused your own key for App Tags. The other pages still work with yours.")
        #expect(topic.adminMessage.contains("App Tags"))
        #expect(topic.identifier == "needsTeamKey.appInformation.appTags")
    }

    @Test func theMessageSaysWhereAndWhatToSend() {
        let message = NeedsTeamKeyTopic.subscriptions.adminMessage
        for words in ["Users and Access", "Integrations", "Admin", ".p8", "Key ID", "Issuer ID"] {
            #expect(message.contains(words), "\(words)")
        }
    }

    @Test func whatAnOwnKeyDoesAndDoesnt() {
        #expect(!KeyLimit.working.contains { !$0.works })
        #expect(KeyLimit.missing.allSatisfy { !$0.works })
        #expect(KeyLimit.missing.first?.title == "Sales, proceeds and subscribers")
        let ids = (KeyLimit.working + KeyLimit.missing).map(\.id)
        #expect(Set(ids).count == ids.count)
    }
}
