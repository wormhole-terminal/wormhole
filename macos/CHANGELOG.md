# Changelog

All notable changes to Wormhole Beta, the next Wormhole (the app in `macos/`), are listed here. The 1.x app's are in
[CHANGELOG.md](../CHANGELOG.md). The format follows [Keep a Changelog 1.1](https://keepachangelog.com/en/1.1.0/),
and versions follow [Semantic Versioning](https://semver.org/spec/v2.0.0.html); each release is tagged
`beta-<version>` (`macos/scripts/release-beta.sh`).

## [Unreleased]

### Added

- The first public beta of the next Wormhole: the everyday terminal with all your terminals in one window, in a
  sidebar instead of tabs, with groups and splits, notes and tasks per terminal, a git Changes and History panel,
  and what runs in each terminal on its row, coding agents among it.
- Wormhole Beta installs beside Wormhole 1.x, with its own settings and data: it doesn't read or change
  anything of 1.x's. It updates itself from the beta channel.
- Theme Studio makes a theme from a few choices, two colours to start with, and shows it on the whole window as you
  go. Fine-Tune has every single colour for when you want it.
- It needs macOS 26 or later.

### Fixed

- Changing a setting, dragging a slider or picking a colour no longer freezes the windows while Settings or Theme Studio is
  open.
- Wormhole Beta no longer asks for the Keychain: the key it keeps your terminals' text with is its own, apart from
  Wormhole 1.x's, and a key it can't read means the text isn't kept instead of a dialog.

[Unreleased]: https://github.com/wormhole-terminal/wormhole/commits/main
