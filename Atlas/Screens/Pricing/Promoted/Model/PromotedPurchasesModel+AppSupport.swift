//
//  PromotedPurchasesModel+AppSupport.swift
//  Atlas
//

import Foundation

/// Whether the app can finish a purchase made on the App Store: read in
/// its project, or answered by the person.
extension PromotedPurchasesModel {
    /// Names the change in Change the App…, so the page finds it again.
    static let changeAppID = "promoted-purchases"

    /// The change to the app's code that's under way, or done.
    var appChange: ChangeAppLink? { changeApp.link(forFinding: Self.changeAppID, appID: app.id) }

    /// Reads the project when it hasn't been for a while; without one, what
    /// the person said stands.
    func lookAtProject(again: Bool = false) async {
        guard again || support.needsScan(app.id), let scan = await scanProject() else { return }
        support.note(scan, for: app.id, liveVersion: liveVersion())
    }

    /// Choose Project Folder… on the question.
    func chooseProjectFolder() async {
        guard chooseProject() else { return }
        await lookAtProject(again: true)
    }

    func answer(_ answer: PromotedAppSupport.Answer) {
        support.note(answer, for: app.id, liveVersion: liveVersion())
    }

    /// Change the App…: the sheet that asks the assistant for the code, or
    /// the change it's already making.
    func changeTheApp() {
        changeApp.present(ChangeAppRequest(
            appID: app.id, appName: app.name, bundleID: app.bundleID,
            title: String(localized: "Finish purchases from the App Store", comment: "kind:title · Change the App…, promoted purchases"),
            why: String(localized: "Someone who buys on the App Store has to land in the app.", comment: "kind:why · Change the App…, promoted purchases"),
            change: String(
                localized: """
                Listen to StoreKit 2’s PurchaseIntent.intents from launch, buy intent.product with the app’s own purchase code, and unlock it. \
                For versions before iOS 16.4, answer paymentQueue(_:shouldAddStorePayment:for:).
                """,
                comment: "kind:description · Change the App…, promoted purchases"
            ),
            findingID: Self.changeAppID
        ))
    }
}
