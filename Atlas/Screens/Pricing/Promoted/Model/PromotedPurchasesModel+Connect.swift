//
//  PromotedPurchasesModel+Connect.swift
//  Atlas
//

import Foundation

extension PromotedPurchasesModel {
    /// Reads the purchases and prices Pricing has, the version on the App
    /// Store and the app's project folder, and shows toasts on its screen.
    func connect(to pricing: PricingViewModel, versions: StoreVersionStore?, launcher: ClaudeCodeLauncher?) {
        let app = app
        products = { [weak pricing] in pricing?.catalog?.products ?? [] }
        price = { [weak pricing] product in
            guard let price = pricing?.productMatrices[product.id]?.sheet.basePrice else { return product.basePriceText }
            return CurrencyFormat.format(price, currency: product.baseCurrencyCode)
        }
        showToast = { [weak pricing] toast, undo in
            pricing?.toast = toast
            pricing?.toastUndo = undo
        }
        liveVersion = { [weak versions] in versions?.versions(for: app.id).first { $0.state.isLive }?.versionString }
        guard let launcher else { return }
        scanProject = { [weak launcher] in
            await launcher?.readProjectFolder(for: app.id) { PromotedAppSupportScanner.scan(folder: $0) } ?? nil
        }
        chooseProject = { [weak launcher] in launcher?.chooseProjectFolder(for: app.id, appName: app.name) != nil }
    }
}
