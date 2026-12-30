//
//  PricedSubscriptionGroupsTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The app's subscriptions, group by group: a group with more than its
/// answer includes is read again on its own, so none is missing.
@Suite("AppStoreConnectClient · priced subscription groups")
struct PricedSubscriptionGroupsTests {
    private static func group(count: Int) -> CannedHTTPResponse {
        let ids = (1...count).map { #"{"type":"subscriptions","id":"s\#($0)"}"# }.joined(separator: ",")
        return CannedHTTPResponse(body: """
        {"data":[{"type":"subscriptionGroups","id":"g1","attributes":{"referenceName":"Plus"},
        "relationships":{"subscriptions":{"data":[\(ids)]}}}],"included":[]}
        """)
    }

    private static func subscriptions(count: Int) -> CannedHTTPResponse {
        let list = (1...count).map { #"{"type":"subscriptions","id":"s\#($0)","attributes":{"name":"Plan \#($0)","productId":"p\#($0)"}}"# }
        return CannedHTTPResponse(body: #"{"data":[\#(list.joined(separator: ","))]}"#)
    }

    private func read(_ transport: FakeHTTPTransport) async throws -> PricingAPIDocument<SubscriptionGroupAttributes> {
        try await AppStoreConnectClient(credentials: TestKeys.credentials(), transport: transport).pricedSubscriptionGroups(appID: "1")
    }

    @Test func aFullGroupIsReadOnItsOwn() async throws {
        let transport = FakeHTTPTransport([], routes: [
            ("/v1/subscriptionGroups/g1/subscriptions", Self.subscriptions(count: 60)),
            ("/v1/apps/1/subscriptionGroups", Self.group(count: AppStoreConnectClient.includedSubscriptionLimit)),
        ])
        let groups = try await read(transport)
        #expect(groups.data.first?.relatedAll("subscriptions").count == 60)
        #expect(groups.included?.count == 60)
        #expect(transport.requests.count == 2)
    }

    @Test func aSmallerOneIsnt() async throws {
        let transport = FakeHTTPTransport([], routes: [("/v1/apps/1/subscriptionGroups", Self.group(count: 3))])
        #expect(try await read(transport).data.first?.relatedAll("subscriptions").count == 3)
        #expect(transport.requests.count == 1)
    }
}
