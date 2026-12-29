//
//  OverviewSheetsPresenter.swift
//  Atlas
//

import SwiftUI

/// The Overview's sheets: Apple's questions, a link, App Review's message
/// and going back to an earlier version of something.
struct OverviewSheetsPresenter: ViewModifier {
    @Bindable var sheets: OverviewSheets
    let performer: OverviewPerformer
    /// App Review's message, for the assistant.
    let reading: (String) -> Void

    @Environment(PushHistory.self) private var history: PushHistory?
    @Environment(PushController.self) private var push: PushController?

    func body(content: Content) -> some View {
        content
            .sheet(item: $sheets.questions) { model in
                QuestionSheet(model: model) { performer.questionsSaved($0.questions.count) }
            }
            .sheet(item: $sheets.link) { model in
                OverviewLinkSheet(model: model) { fix, address in Task { await performer.saveLink(fix, to: address) } }
            }
            .sheet(isPresented: $sheets.pastesMessage) {
                OverviewRejectionSheet(
                    version: performer.release?.versionString ?? "", client: performer.plan.client, onSend: reading,
                    onOpenAppStoreConnect: { performer.perform(.openAppStoreConnect) }
                )
            }
            .sheet(item: $sheets.restoring) { plan in
                ResultRestoreSheet(plan: plan) {
                    Task { await performer.restore(plan.change, records: history?.records ?? [], push: push) }
                }
            }
    }
}
