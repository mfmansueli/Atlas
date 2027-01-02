//
//  AppStoreConnectClient+Experiments.swift
//  Atlas
//

import Foundation

/// Product Page Optimization: the app's tests, a new test with one
/// treatment and its languages, a library asset placed on a treatment's
/// page, starting and stopping the test, and putting a treatment on the
/// app's page. The asset's upload is the App Asset
/// Library's (`AppStoreConnectClient+AssetLibrary`).
extension AppStoreConnectClient {
    /// The most pages of tests read; an app has a few.
    private static let experimentPageLimit = 5

    /// Every test the app has had, finished ones too.
    func productPageExperiments(appID: StoreApp.ID) async throws -> [ProductPageExperiment] {
        var path: String? = ProductPageExperimentRequests.experimentsPath(appID: appID)
        var experiments: [ProductPageExperiment] = []
        var pages = 0
        while let next = path, pages < Self.experimentPageLimit {
            let page = try await ProductPageExperimentRequests.experiments(in: fetch(next).data)
            experiments += page.experiments
            path = page.next?.absoluteString
            pages += 1
        }
        return experiments
    }

    /// A test's treatments, with when one was applied to the page.
    func productPageTreatments(experimentID: String) async throws -> [ProductPageTreatment] {
        let path = ProductPageExperimentRequests.treatmentsPath(experimentID: experimentID)
        return try await ProductPageExperimentRequests.treatments(in: fetch(path).data)
    }

    /// A treatment's languages, each with the artwork placed on its page.
    func productPageTreatmentLocalizations(treatmentID: String) async throws -> [ProductPageTreatmentLocalization] {
        let path = ProductPageExperimentRequests.treatmentLocalizationsPath(treatmentID: treatmentID)
        return try await ProductPageExperimentRequests.treatmentLocalizations(in: fetch(path).data)
    }

    /// A draft test on the app's iOS page.
    func createProductPageExperiment(appID: StoreApp.ID, name: String, trafficProportion: Int) async throws -> ProductPageExperiment {
        let request = ProductPageExperimentRequests.createExperiment(appID: appID, name: name, trafficProportion: trafficProportion)
        return try await ProductPageExperimentRequests.experiment(in: send(request).data)
    }

    func createProductPageTreatment(experimentID: String, name: String) async throws -> ProductPageTreatment {
        try await createProductPageTreatment(experimentID: experimentID, name: name, iconName: nil)
    }

    /// A treatment that also shows `iconName`, an icon in the app's build.
    func createProductPageTreatment(experimentID: String, name: String, iconName: String?) async throws -> ProductPageTreatment {
        let request = ProductPageExperimentRequests.createTreatment(experimentID: experimentID, name: name, iconName: iconName)
        return try await ProductPageExperimentRequests.treatment(in: send(request).data)
    }

    func createProductPageTreatmentLocalization(treatmentID: String, locale: String) async throws -> ProductPageTreatmentLocalization {
        let request = ProductPageExperimentRequests.createTreatmentLocalization(treatmentID: treatmentID, locale: locale)
        return try await ProductPageExperimentRequests.treatmentLocalization(in: send(request).data)
    }

    /// Shows `asset` on the treatment's page in one language, e.g. as its
    /// product page header.
    func createProductPageTreatmentPlacement(
        placementType: String, placementGroup: String, asset: AssetLibraryAsset, treatmentLocalizationID: String
    ) async throws -> AssetLibraryPlacement {
        let request = ProductPageExperimentRequests.createTreatmentPlacement(
            placementType: placementType, placementGroup: placementGroup, asset: asset, treatmentLocalizationID: treatmentLocalizationID
        )
        return try await AssetLibraryRequests.placement(in: send(request).data)
    }

    /// Starts an approved test, or one Apple does not have to review.
    func startProductPageExperiment(id: String) async throws {
        _ = try await send(ProductPageExperimentRequests.startExperiment(id: id))
    }

    /// Ends a running test: everyone sees the page as it is again.
    func stopProductPageExperiment(id: String) async throws {
        _ = try await send(ProductPageExperimentRequests.stopExperiment(id: id))
    }

    /// Puts a treatment's screenshots and App Previews on one App Store
    /// version. On the live one, the test ends and there's no way back.
    func promoteProductPageTreatment(id: String, storeVersionID: String) async throws {
        _ = try await send(ProductPageExperimentRequests.promoteTreatment(id: id, storeVersionID: storeVersionID))
    }

    /// Deletes a draft test.
    func deleteProductPageExperiment(id: String) async throws {
        _ = try await send(ProductPageExperimentRequests.deleteExperiment(id: id))
    }
}
