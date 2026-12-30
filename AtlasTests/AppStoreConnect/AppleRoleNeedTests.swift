//
//  AppleRoleNeedTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The roles a refused request takes, by App Store Connect Help's
/// "Required role", and what each kind of key can do about it.
@Suite("Roles a request takes")
struct AppleRoleNeedTests {
    @Test(arguments: [
        ("POST", "/v1/customerReviewResponses", [AppleRole.accountHolder, .admin, .customerSupport]),
        ("DELETE", "/v1/customerReviewResponses/r1", [.accountHolder, .admin, .customerSupport]),
        ("PATCH", "/v1/appStoreVersionLocalizations/1", [.accountHolder, .admin, .appManager, .marketing]),
        ("POST", "/v1/appStoreVersionReleaseRequests", [.accountHolder, .admin, .appManager]),
        ("POST", "/v1/appPriceSchedules", [.accountHolder, .admin, .appManager]),
        ("POST", "/v1/subscriptions", [.accountHolder, .admin, .appManager, .developer, .marketing]),
        ("POST", "/v1/subscriptionPrices", [.accountHolder, .admin, .appManager]),
        ("POST", "/v1/analyticsReportRequests", [.admin]),
        ("GET", "/v1/analyticsReports/1/instances", [.admin, .finance, .sales]),
        ("GET", "/v1/salesReports", [.admin, .finance, .sales]),
        ("GET", "/v1/apps/1/customerReviews", [.accountHolder, .admin, .appManager, .customerSupport, .developer, .marketing]),
        ("POST", "/v1/somethingNew", [.accountHolder, .admin, .appManager]),
        ("GET", "", [.accountHolder, .admin, .appManager]),
    ])
    func aRequestNamesItsRoles(method: String, path: String, roles: [AppleRole]) {
        #expect(AppleRole.able(toSend: method, path: path) == roles)
    }

    /// No team key can have the Account Holder role.
    @Test func aTeamKeyIsReplacedByOneThatCan() {
        let need = AppleRoleNeed(roles: [.accountHolder, .admin, .customerSupport], keyKind: .team)
        let names = ["Admin", "Customer Support"].formatted(.list(type: .or))
        #expect(need.step == "This key can’t do that. Use a key with the \(names) role.")
    }

    @Test func anOwnKeyFollowsThePersonsRole() {
        let need = AppleRoleNeed(roles: [.accountHolder, .admin, .customerSupport], keyKind: .individual)
        let names = ["Account Holder", "Admin", "Customer Support"].formatted(.list(type: .or))
        #expect(need.step == "Your role can’t do that. It takes \(names).")
    }

    @Test(arguments: AppleRole.allCases)
    func everyRoleHasItsName(role: AppleRole) {
        #expect(!role.title.isEmpty)
    }

    /// README-DS §9: a why is at most 110 characters, also with the longest list.
    @Test func theSentencesStayShort() {
        for roles in [AppleRole.managers, AppleRole.editors, AppleRole.replyWriters, AppleRole.reportReaders] {
            for kind in AppStoreConnectKeyKind.allCases {
                #expect(AppleRoleNeed(roles: roles, keyKind: kind).step.count <= 110)
            }
        }
    }
}
