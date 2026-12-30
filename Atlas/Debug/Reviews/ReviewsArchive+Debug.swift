//
//  ReviewsArchive+Debug.swift
//  Atlas
//

#if DEBUG
import Foundation

extension ReviewsArchive {
    /// The sample's replies and groups, as if `client` had written them.
    func written(by client: String) -> ReviewsArchive {
        var archive = self
        archive.suggestions = suggestions.mapValues { suggestion in
            var suggestion = suggestion
            suggestion.source = client
            return suggestion
        }
        archive.themes = themes.map { theme in
            var theme = theme
            theme.source = client
            return theme
        }
        return archive
    }
}
#endif
