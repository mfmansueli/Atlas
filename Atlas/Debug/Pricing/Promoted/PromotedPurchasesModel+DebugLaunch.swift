//
//  PromotedPurchasesModel+DebugLaunch.swift
//  Atlas
//

#if DEBUG
import Foundation

extension PromotedPurchasesModel {
    /// Brings a DEBUG scene to its starting state. Does nothing outside
    /// DEBUG scenes.
    func applyDebugLaunch(from services: any PromotedPurchasesServices) {
        guard let launch = (services as? SamplePromotedPurchasesServices)?.launch else { return }
        // Only the scene's word: it has no project to look in.
        scanProject = { nil }
        if launch.waitsForBuild {
            liveVersion = { "1.4" }
            support.note(PromotedAppSupport.Scan(evidence: nil, readAt: .now), for: app.id, liveVersion: "1.4")
            let evidence = PromotedAppSupport.Evidence(what: "PurchaseIntent", file: "Lumen/App/LumenApp.swift", line: 24)
            support.note(PromotedAppSupport.Scan(evidence: evidence, readAt: .now), for: app.id, liveVersion: "1.4")
        } else if let answer = launch.answer {
            support.note(answer, for: app.id, liveVersion: nil)
        }
        for run in launch.runs { studio.begin(run) }
        if let picture = launch.chosenPicture {
            let draft = PromotedPictureDraft(app: app, folder: folder)
            draft.take(picture.data, fileName: picture.fileName)
            makeDraft = { draft }
        }
        guard let sheet = launch.sheet else { return }
        // The page has to be there to present it.
        Task {
            try? await Task.sleep(for: .seconds(1))
            self.sheet = sheet
        }
    }
}
#endif
