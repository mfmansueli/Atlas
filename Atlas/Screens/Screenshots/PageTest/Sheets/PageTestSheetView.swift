//
//  PageTestSheetView.swift
//  Atlas
//

import SwiftUI

/// The sheet the page test's page shows.
struct PageTestSheetView: View {
    let model: PageTestModel
    let sheet: PageTestSheet

    var body: some View {
        switch sheet {
        case let .version(id):
            PageTestVersionSheet(editor: model.editor(for: id), model: model)
        case .people:
            PageTestPeopleSheet(model: model)
        case .submit:
            PageTestSubmitSheet(model: model)
        case let .use(id):
            if let test = model.stage.test, let version = test.version(id: id) {
                PageTestUseSheet(model: model, test: test, version: version)
            }
        case let .confirm(confirmation):
            PageTestConfirmSheet(confirmation: confirmation) { model.sheet = nil } onConfirm: {
                Task { await model.confirm(confirmation) }
            }
        }
    }
}
