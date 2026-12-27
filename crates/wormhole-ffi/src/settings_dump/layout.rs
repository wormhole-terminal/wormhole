//! How the Swift app arranges the settings: the order of its pages, and the pages whose rows it groups its own
//! way. The rows and their words stay core's; a page that is not here has core's groups.

use wormhole_core::config::settings_index::{NavGroup, SectionId};
use wormhole_text::Key;
use wormhole_text::keys::{
    SETTINGS_APPEARANCE_GROUP_ACCENT, SETTINGS_APPEARANCE_GROUP_THEME, SETTINGS_APPEARANCE_GROUP_TITLE_ROW,
    SETTINGS_APPEARANCE_GROUP_TRANSPARENCY, SETTINGS_APPEARANCE_GROUP_WINDOW,
    SETTINGS_TERMINAL_GROUP_BEHAVIOUR, SETTINGS_TERMINAL_GROUP_BELL, SETTINGS_TERMINAL_GROUP_IMAGES,
    SETTINGS_TERMINAL_GROUP_OPENING, SETTINGS_TERMINAL_GROUP_PRIVACY, SETTINGS_TERMINAL_GROUP_SCROLLBACK,
    SETTINGS_TERMINAL_GROUP_SHELL, SETTINGS_TERMINAL_GROUP_WORKTREES,
};

pub(super) struct OwnGroup {
    pub title: Option<Key>,
    pub entries: &'static [&'static str],
}

const fn group(title: Key, entries: &'static [&'static str]) -> OwnGroup {
    OwnGroup { title: Some(title), entries }
}

const APPEARANCE: &[OwnGroup] = &[
    OwnGroup { title: None, entries: &["appearance-preview"] },
    group(SETTINGS_APPEARANCE_GROUP_THEME, &["theme-mode", "theme"]),
    group(SETTINGS_APPEARANCE_GROUP_ACCENT, &["primary-color", "branch-color"]),
    group(SETTINGS_APPEARANCE_GROUP_TITLE_ROW, &["title-row"]),
    group(SETTINGS_APPEARANCE_GROUP_TRANSPARENCY, &["opacity", "blur", "liquid-glass", "translucent"]),
    group(
        SETTINGS_APPEARANCE_GROUP_WINDOW,
        &["one-background", "borders", "status-bar", "smooth-resize", "icon-animations"],
    ),
];

const TERMINAL: &[OwnGroup] = &[
    group(SETTINGS_TERMINAL_GROUP_SHELL, &["default-shell", "shells"]),
    group(SETTINGS_TERMINAL_GROUP_BEHAVIOUR, &["terminal-font", "meta", "split-gaps"]),
    group(SETTINGS_TERMINAL_GROUP_SCROLLBACK, &["scrollback", "restore-text", "minimap", "never-hide-lines"]),
    group(SETTINGS_TERMINAL_GROUP_OPENING, &["open-in", "default-terminal"]),
    group(SETTINGS_TERMINAL_GROUP_WORKTREES, &["worktree-base", "worktree-clone-build-folders"]),
    group(SETTINGS_TERMINAL_GROUP_BELL, &["bell-sound", "bell-visual"]),
    group(SETTINGS_TERMINAL_GROUP_IMAGES, &["image-memory"]),
    group(
        SETTINGS_TERMINAL_GROUP_PRIVACY,
        &["clipboard-read", "clipboard-write", "screen-checksum", "window-ops", "title-report"],
    ),
];

pub(super) fn groups(id: SectionId) -> Option<&'static [OwnGroup]> {
    match id {
        SectionId::Appearance => Some(APPEARANCE),
        SectionId::Terminal => Some(TERMINAL),
        _ => None,
    }
}

/// The run of the nav a page is in: Coding agents stands with the other pages about terminals, not alone.
pub(super) fn nav(id: SectionId) -> NavGroup {
    if id == SectionId::Agents { NavGroup::Work } else { id.info().nav }
}

/// Core's order, with Import after the pages people come back to: it is used once.
pub(super) fn sections() -> impl Iterator<Item = SectionId> {
    SectionId::ALL.into_iter().filter(|id| *id != SectionId::Import).flat_map(|id| {
        let import = (id == SectionId::Updates).then_some(SectionId::Import);
        import.into_iter().chain([id])
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    /// A row added to core shows up here too: every row of a page arranged here is in exactly one of its groups.
    #[test]
    fn an_arranged_page_has_every_row_of_cores_once() {
        for id in SectionId::ALL {
            let Some(own) = groups(id) else { continue };
            let mut placed: Vec<_> = own.iter().flat_map(|g| g.entries).copied().collect();
            let core = id.groups().iter().flat_map(|g| g.entries).map(|e| e.id);
            let mut core: Vec<_> = core.filter(|e| !super::super::GPUI_ONLY.contains(e)).collect();
            placed.sort_unstable();
            core.sort_unstable();
            assert_eq!(placed, core, "{id:?}");
        }
    }

    #[test]
    fn every_page_is_listed_once() {
        assert_eq!(sections().count(), SectionId::ALL.into_iter().count());
    }
}
