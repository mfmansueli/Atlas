//
//  SidebarSectionClicks.swift
//  Atlas
//

/// Tells a click that opens a section from one on the section already
/// showing, which goes back to its list. The sidebar's list reports only a
/// new selection, as the mouse goes down; a click on the row that's already
/// selected reaches just the row, as the mouse comes up.
struct SidebarSectionClicks {
    /// The section the mouse opened, until its click ends.
    private var opened: AppWorkspaceSection?

    /// The list's selection changed, with the mouse or from the keyboard.
    mutating func didOpen(_ section: AppWorkspaceSection, withMouse: Bool) {
        opened = withMouse ? section : nil
    }

    /// A click on a section's row ended: whether the section was already
    /// showing when it began.
    mutating func isAgain(_ section: AppWorkspaceSection, showing: AppWorkspaceSection) -> Bool {
        let wasOpened = opened == section
        opened = nil
        return section == showing && !wasOpened
    }
}
