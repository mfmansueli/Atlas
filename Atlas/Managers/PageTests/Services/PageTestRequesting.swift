//
//  PageTestRequesting.swift
//  Atlas
//

import Foundation

/// The calls a page test makes at Apple: the tests, a test with its
/// versions, starting, stopping and deleting it, and using a version. The
/// versions' screenshots and App Previews go through the push transport.
protocol PageTestRequesting: Sendable {
    /// Every test the app has had, finished ones too.
    func productPageExperiments(appID: StoreApp.ID) async throws -> [ProductPageExperiment]
    func createProductPageExperiment(appID: StoreApp.ID, name: String, trafficProportion: Int) async throws -> ProductPageExperiment
    /// A version; `iconName` is an icon already in the app's build.
    func createProductPageTreatment(experimentID: String, name: String, iconName: String?) async throws -> ProductPageTreatment
    func createProductPageTreatmentLocalization(treatmentID: String, locale: String) async throws -> ProductPageTreatmentLocalization
    func startProductPageExperiment(id: String) async throws
    func stopProductPageExperiment(id: String) async throws
    func deleteProductPageExperiment(id: String) async throws
    /// The version's screenshots and App Previews on one App Store version.
    func promoteProductPageTreatment(id: String, storeVersionID: String) async throws
}

extension AppStoreConnectClient: PageTestRequesting {}
