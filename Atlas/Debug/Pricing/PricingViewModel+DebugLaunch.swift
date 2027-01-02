//
//  PricingViewModel+DebugLaunch.swift
//  Atlas
//

#if DEBUG
import Foundation

extension PricingViewModel {
    /// Brings a DEBUG scene to its starting state through the same calls a
    /// person's clicks make. Does nothing outside DEBUG scenes. A scene with
    /// a launch opens on the selected product's page unless
    /// `showsProducts` keeps the cards.
    func applyDebugOpening(from services: any PricingServices) {
        guard let debug = services as? SamplePricingServices else { return }
        productFacts.reader = DebugPricingProductFactsReader(fails: debug.launch?.failsProductFacts ?? false)
        waysToPay.reader = DebugWaysToPayReader(state: debug.launch?.waysToPay?.state ?? .off)
        if let state = debug.launch?.reviewShots { applyReviewShotsDebugOpening(state) }
        if debug.launch?.hasSampleOffers == true {
            let reader = DebugSubscriptionOffersReader()
            setup.reader = reader
            setup.codeValues = reader
        }
    }

    func applyDebugLaunch(from services: any PricingServices) async {
        guard let launch = (services as? SamplePricingServices)?.launch else { return }
        if let today = launch.today { self.today = { today } }
        if let productID = launch.productID { await select(productID: productID) }
        applyDebugStrategy(launch)
        if let matrix {
            await applyDebugEdits(launch, to: matrix)
        }
        await applyDebugViews(launch)
        if launch.showsImport {
            let prices = matrix?.sheet.prices
            strategy.previewImport(text: PricingSampleData.customIndexCSV, fileName: PricingSampleData.customIndexFileName) { territory in
                prices?[territory.id]?.equalizationMultiplier
            }
        }
        if launch.refreshes {
            Task { await reload() }
        }
        await applyDebugSheets(launch)
        if let state = launch.reviewShots { await applyReviewShotsDebugLaunch(state) }
        await applyPriceTestsDebugLaunch(launch.priceTests)
        await applyProductPageDebugLaunch(launch.productPage ?? debugPageRoute(launch))
        await applyCountriesDebugLaunch(launch)
        applyDebugArrival(launch)
        page = launch.pricingPage ?? page
        await applyWaysToPayDebugLaunch(launch.waysToPay)
        if launch.closesProductPage { productRoute = nil }
    }

    private func applyDebugSheets(_ launch: PricingDebugLaunch) async {
        if let sheet = launch.sheet { applyDebugSheet(sheet) }
        if let sheet = launch.offerSheet, let product = catalog?.product(id: SamplePricingCatalog.lumenMonthlyID) {
            await setup.load([product])
            open(sheet.route(for: product))
        }
        if let sheet = launch.inAppPurchaseOfferSheet, let purchase = catalog?.product(id: SamplePricingCatalog.lumenLifetimeID) {
            await setup.load([purchase])
            openInAppPurchaseOffer(sheet.route(for: purchase))
        }
    }

    /// Scenes without a page of their own open the selected product's.
    private func debugPageRoute(_ launch: PricingDebugLaunch) -> PricingProductRoute? {
        guard !launch.showsProducts, let id = selectedProductID ?? catalog?.defaultProduct?.id else { return nil }
        return PricingProductRoute(productID: id, tab: launch.productTab ?? .pricesByCountry)
    }

    /// A queued product, or a country's price opened from elsewhere.
    private func applyDebugArrival(_ launch: PricingDebugLaunch) {
        if launch.queuesNewInAppPurchase { queueNewInAppPurchase(newInAppPurchaseDefaults()) }
        if !launch.levels.isEmpty, let product = selectedProduct, let levels = subscriptionLevels(containing: product) {
            SubscriptionLevelsQueue(app: app, queue: queue).write(launch.levels, in: levels, source: .you, at: today())
        }
        if let alpha2 = launch.analyticsTerritory { showTerritoryPreview(alpha2: alpha2) }
    }

    private func applyDebugSheet(_ sheet: PricingDebugSheet) {
        switch sheet {
        case .newInAppPurchase:
            setup.isNewInAppPurchaseSheetPresented = true
        case let .introductoryOffer(productID):
            if let product = catalog?.product(id: productID) { openIntroductoryOffer(for: product) }
        case let .reviewScreenshot(productID):
            if let product = catalog?.product(id: productID) { openReviewScreenshot(for: product) }
        case let .levels(productID):
            if let product = catalog?.product(id: productID) { openLevels(of: product) }
        case .newSubscription:
            isNewSubscriptionSheetPresented = true
        }
    }

    private func applyDebugStrategy(_ launch: PricingDebugLaunch) {
        if let strategy = launch.strategy {
            self.strategy.replace(with: strategy)
            strategyDidChange()
        }
        strategy.collapsedSections = launch.collapsedSections
        if let suggestion = launch.strategySuggestion { modes.suggestStrategy(suggestion, for: app.id) }
        if launch.showsInspector { isInspectorPresented = true }
    }

    /// The tab, view, offer and sheet a scene shows.
    private func applyDebugViews(_ launch: PricingDebugLaunch) async {
        if let territoryID = launch.previewTerritoryID { previewTerritoryID = territoryID }
        if launch.opensPreviewMenu {
            await DebugWindowReady.wait()
            isPreviewMenuPresented = true
        }
        if let offerID = launch.offerID {
            await loadOffers()
            selectedOfferID = offerID
        }
        if launch.showsSchedule {
            await loadSubscribers()
            isScheduleSheetPresented = true
        }
    }

    private func applyDebugEdits(_ launch: PricingDebugLaunch, to matrix: PriceMatrixModel) async {
        if launch.follows {
            followedProductIDs.insert(matrix.product.id)
            await matrix.follow()
        }
        if !launch.appliedSuggestions.isEmpty {
            await matrix.applySuggestion(to: launch.appliedSuggestions)
        }
        for (territoryID, price) in launch.manualPrices.sorted(by: { $0.key < $1.key }) {
            await matrix.setPrice(territoryID, to: price)
        }
        if let schedule = launch.schedule { matrix.setSchedule(schedule) }
    }
}
#endif
