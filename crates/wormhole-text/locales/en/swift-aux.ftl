# The Swift app's secondary windows: the quit, close and restart questions, About and Licenses, the update window,
# the project trust window and the first-run intro (the GPUI app writes the intro's words in Rust, so they live here).
# Words the GPUI app has a message for (the Session Hosts window, the agent approval sheet, the Settings pages) are
# those messages; this file holds only what has none.

## The question before quitting

# The button that quits and keeps the terminals the app can keep.
dialog-quit = Quit

# The button that quits and ends every terminal.
dialog-quit-end-all = Quit and End All

dialog-quit-title = Quit { -brand }?

dialog-quit-end-all-title = Quit and End All Terminals?

# The box under the question: whether the terminals keep running in a background helper.
dialog-keep-running = Keep terminals running in the background

## The question when the app cannot start

# The title of the question an app started from its icon shows when it cannot go on. { $name } is the app's name.
launch-failed-title = { $name } can't start

# The line under the reason: where the app writes what it did. { $folder } is the folder of its logs.
launch-failed-logs = The logs are in { $folder }.

# The button that closes the question and ends the app.
launch-failed-quit = Quit

## The questions before closing a terminal, a group or a window

# { $name } is the terminal's name in the sidebar.
close-session-title = Close “{ $name }”?

# { $name } is the group's name in the sidebar.
close-group-title = Close the group “{ $name }”?

# Stands for the agent's name when the question does not know it: "Its agent is still working."
close-its-agent = Its agent

close-agent-waiting = An agent is waiting for an answer.
close-agent-working = An agent is still working.
close-command-running = A command is still running.

# { $list } is the programs that end, such as "claude, npm run dev".
close-still-running = Still running: { $list }.

# { $who } is an agent's name, or "Its agent".
close-is-working = { $who } is still working.

# The same for an agent that waits. { $who } is an agent's name, or "Its agent".
close-is-waiting = { $who } is waiting for an answer.

close-shell-ends = Its shell ends.
close-ends-process = Closing ends the process.
close-ends-them = Closing ends them.

close-window-one = The terminal in this window will end.

# { $count } is a whole number of terminals, two or more.
close-window-many = The { $count } terminals in this window will end.

close-group-one = The terminal in this group will end.

# { $count } is a whole number of terminals, two or more.
close-group-many = The { $count } terminals in this group will end.

# Ends a list of programs or terminals that is cut short. { $count } is a whole number of those left out.
close-and-more = and { $count } more

## The question before restarting to use an update

update-restart-title = Restart to Update?
update-restart = Restart
update-restart-when-idle = Restart When Idle
update-later = Later
update-restart-note = Your terminals come back after the restart, but what runs in them ends.

# What a terminal in that question is doing. { $agent } is the agent's name.
restart-agent-working = { $agent } is working

# The same for an agent that waits for an answer. { $agent } is the agent's name.
restart-agent-waiting = { $agent } is waiting for an answer
restart-still-working = still working
restart-waiting-for-you = waiting for you
restart-command-running = a command is running

## About and Licenses

about-title = About { -brand }

# The version line of About. { $version } is the number.
about-version = Version { $version }

# Added after the version of a build made for development.
about-debug-build = (debug build)

licenses-title = Licenses
licenses-search = Search packages or licenses
licenses-no-match = No package matches.

# A package that declares no license, in the list.
licenses-none = no license declared

# Under the list. { $total } is a whole number of packages.
licenses-count = { $total ->
    [one] 1 package
   *[other] { $total } packages
}

# Under the list while a search narrows it. { $shown } and { $total } are whole numbers of packages.
licenses-count-of = { $shown } of { $total } packages

# { $license } is the license's name, such as MIT.
licenses-license = License: { $license }

licenses-no-license = No license declared
licenses-no-file = This package doesn’t include a license file. The license above is what its Cargo.toml declares; see the repository for the full text.
licenses-unreadable = The list of licenses could not be read.

## The update window

# The name of the update channel that gets a build of every change.
aux-updates-preview = Preview
aux-updates-channel-description = Preview also gets a build of every change once it passes the tests, and shows the feature flags

# { $ago } is how long ago, as the system words it ("4 minutes ago").
aux-updates-checked-ago = Checked { $ago }.

aux-updates-restart-when-idle = Restart when idle

# { $received } of { $expected } is the size downloaded so far of the whole, each with its unit.
update-download-progress = { $received } of { $expected }

# { $version } is the number.
update-available = { -brand } { $version } is available.

# Once it is installed. { $version } is the number.
update-ready = { -brand } { $version } is ready. Restart to use it.

update-security = Security update
update-release-notes = What’s new
update-no-notes = This release has no notes.

# { $why } is what went wrong.
update-failed = The update failed: { $why }

# Shown by a build that has no update feed to ask.
update-no-feed = This is a development build; it doesn't update itself.

## The names of the intro's animations

intro-style-emerge = Emerge
intro-style-vortex = Edge Vortex
intro-style-collapse = Collapse
intro-style-ftl = FTL Jump
intro-style-aurora = Aurora
intro-style-tentacles = Tentacles
intro-style-voyage = Voyage
intro-style-glow = Glow

## The close question's buttons and the worktree lines

close-confirm-session = Close
close-confirm-group = Close Group
close-window-title = Close this window?
close-confirm-window = Close Window

# The open panel's button (File → Open Folder…).
open-folder-prompt = Open

# { $branch } is the worktree's branch, { $folder } its folder.
worktree-close-one-dirty = Its worktree { $branch } at { $folder } was made by Wormhole. It has uncommitted changes, so it stays.
# { $branch } is the worktree's branch, { $folder } its folder.
worktree-close-one-clean = Its worktree { $branch } at { $folder } was made by Wormhole. Close keeps it; Close and Remove Worktree deletes its folder (the branch stays).
worktree-close-remove-one = Close and Remove Worktree
worktree-close-remove-many = Close and Remove Worktrees

# { $names } lists each worktree as "<branch> at <folder>".
worktree-close-group-lead-one = Wormhole made the worktree { $names }.
# { $names } lists each worktree as "<branch> at <folder>".
worktree-close-group-lead-many = Wormhole made the worktrees { $names }.
worktree-close-group-none = They have changes or other terminals in them, so they stay.
worktree-close-group-all = Close keeps them; Close and Remove Worktrees deletes their folders (the branches stay).
worktree-close-group-some = Close keeps them; Close and Remove Worktrees deletes the folders without changes or other terminals (the branches stay).
# One entry of that list.
worktree-close-entry = { $branch } at { $folder }
