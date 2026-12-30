//
//  PromotedContrastDebugScene.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// The parts of Pricing → Promoted that change with Increase Contrast,
/// drawn that way: the note, a row and the App Store preview, without the
/// main window, whose pages take the contrast from the system.
struct PromotedContrastDebugScene: View {
    @State private var model: PromotedPurchasesModel

    init(services: SamplePromotedPurchasesServices) {
        let model = PromotedPurchasesModel(app: DebugFixtures.lumen, services: services, queue: ChangeQueue(changes: []))
        model.applyDebugLaunch(from: services)
        _model = State(initialValue: model)
    }

    var body: some View {
        HStack(alignment: .top, spacing: Spacing.large) {
            VStack(alignment: .leading, spacing: Spacing.medium) {
                PromotedAppSupportNote(model: model, hasPurchases: true)
                PromotedPurchasesCard(list: model.list, model: model)
            }
            PromotedStorePreviewView(preview: model.list.preview, app: model.app)
                .frame(width: Metrics.promotedPreviewWidth)
        }
        .padding(Spacing.xLarge)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Palette.content)
        .environment(\._colorSchemeContrast, .increased)
        .task { await model.loadIfNeeded() }
    }
}
#endif
