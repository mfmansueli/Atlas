//
//  AppInformationDebugScenes+OffSale.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// `info-comp-offsale`: Apple keeps Lumen Journal off sale in China mainland
/// (a game without its approval number), in Brazil (a tax form) and in
/// three countries for its age rating; the person can fix the first two.
extension AppInformationDebugScenes {
    static let offSaleIDs = ["info-comp-offsale"]

    @MainActor
    static func offSaleScene(_ id: String) -> AnyView? {
        guard id == "info-comp-offsale" else { return nil }
        return scene(lumenCompliance: SampleAppInformationContent.complianceOffSale) { $0.page = .appCompliance }
    }
}
#endif
