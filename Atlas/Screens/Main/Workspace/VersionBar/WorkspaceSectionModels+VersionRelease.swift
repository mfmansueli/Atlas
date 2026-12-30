//
//  WorkspaceSectionModels+VersionRelease.swift
//  Atlas
//

import Foundation

extension WorkspaceSectionModels {
    /// The app's release model while it's about `context`'s next version:
    /// what a page's version bar cancels or releases. Nil when it wasn't
    /// read yet, or is about another version.
    func release(of context: StoreVersionContext) -> ReleaseViewModel? {
        guard let release = keptModels(for: context.appID)?.release, let id = release.status?.version.id,
              id == context.next.apple?.id else { return nil }
        return release
    }
}
