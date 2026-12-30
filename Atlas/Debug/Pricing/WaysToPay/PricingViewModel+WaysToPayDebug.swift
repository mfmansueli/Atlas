//
//  PricingViewModel+WaysToPayDebug.swift
//  Atlas
//

#if DEBUG
import Foundation

extension PricingViewModel {
    /// DEBUG-only: reads the scene's ways to pay, then does what it asks.
    func applyWaysToPayDebugLaunch(_ launch: WaysToPayDebugLaunch?) async {
        guard let launch, let id = productRoute?.productID, let product = catalog?.product(id: id) else { return }
        waysToPay.reader = DebugWaysToPayReader(state: launch.state)
        guard launch.state != .loading else { return }
        await loadWaysToPay(for: product)
        for action in launch.actions { await run(action, on: product) }
    }

    private func run(_ action: WaysToPayDebugLaunch.Action, on product: PricingProduct) async {
        switch action {
        case let .edit(way):
            await editWay(way, product: product)
        case let .groupPrices(prices, startDay):
            guard let editor = waysToPay.groupsEditor else { return }
            for (step, price) in zip(editor.steps, prices) { editor.setPrice(price, of: step.id) }
            editor.startDay = startDay
        case let .monthlyPrice(price):
            waysToPay.monthlyEditor?.setPrice(price)
            await waysToPay.monthlyEditor?.finishFilling()
        case let .add(way):
            await addWay(way, product: product)
        case .chooseCountries:
            waysToPay.isChoosingCountries = true
        case let .countries(ids):
            waysToPay.monthlyEditor?.choose(ids, isEverywhere: false)
        case let .confirm(confirmation):
            waysToPay.confirmation = confirmation
        case let .confirmed(confirmation):
            confirmWaysToPay(confirmation, product: product)
        case let .suggest(way):
            waysToPay.suggestions.add(DebugWaysToPay.suggestion(way, productID: product.id), for: app.id)
        }
    }
}
#endif
