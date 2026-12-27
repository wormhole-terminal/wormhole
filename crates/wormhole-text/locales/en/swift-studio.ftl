# Words of the Swift app's Theme Studio, font picker, terminal view and key caps that the GPUI app has no line for.
# The ids follow the areas of the other catalogs (`studio-`, `terminal-`, `notice-`, `settings-fonts-`).

## Theme Studio

studio-name-field = Theme name

# The question before a theme file goes to the Trash; the first line is settings-appearance-trash-message.
studio-trash-detail = A theme in use falls back to the default theme, and unsaved edits are dropped.

## Theme Studio: theme files

studio-folder-too-large = A theme file is at most 256 KiB.

# { $name } is the file's name.
studio-folder-link = { $name } is a link, which is never followed.

## Theme Studio: The toolbar
studio-new-theme = New Theme
studio-new-from-scratch = From Scratch…
studio-new-from-theme = From a Theme…
studio-preview-menu = Preview
studio-preview-sidebar = Sidebar
studio-preview-panel = Right Panel
studio-preview-panel-shows = Right Panel Shows
studio-more = More
studio-use-theme = Use This Theme

## Theme Studio: The Theme tab
studio-based-on = Based on
studio-based-on-nothing = Nothing, made from scratch
studio-section-colors = Colours
studio-section-terminal = Terminal colours
studio-contrast-soft = Soft
studio-contrast-strong = Strong
studio-strength-muted = Muted
studio-strength-vivid = Vivid
studio-section-shape = Shape
studio-corners-square = Square
studio-corners-round = Round
studio-sixteen-colors = The terminal’s 16 colours
studio-every-color = Every single colour
studio-open-fine-tune = Open Fine-Tune
studio-follows-note = A theme that follows another version sets only what you change here.
studio-worked-out-note = Everything else in the app follows these settings.
studio-reset-hint = Back to the worked-out value

## Theme Studio: The Window tab
studio-window-background = Background
studio-window-sidebar = Sidebar
studio-window-terminal = Terminal
studio-window-more = More
studio-window-text-size = Text size
studio-window-note = These are your own settings. They change your windows right away and stay the same with every theme.

## Theme Studio: Fine-Tune
studio-fine-search = Search colours
studio-fine-changed = Changed
studio-fine-changed-hint = Show only what you set by hand
studio-fine-nothing = Nothing changed by hand
studio-fine-nothing-note = Set a colour here and it stays as it is, whatever the settings say.
studio-fine-low-contrast = Hard to read here. Click to fix it.

## Theme Studio: New Theme
studio-new-scratch-note = Pick two colours. The rest is worked out from them, and you can change all of it later.
studio-new-copy-note = You get a copy to change. The original stays as it is.
studio-new-search = Search themes
studio-new-default-name = My Theme
studio-new-create = Create
studio-backdrops = Preview background
studio-unsaved-lost = Your changes are lost if you don’t save them.

## Theme Studio: the choices
studio-start-scratch = From Scratch
studio-start-theme = From a Theme
studio-tab-theme = Theme
studio-tab-window = Window
studio-tab-fine = Fine-Tune
studio-style-own = Theme’s own
studio-style-balanced = Balanced
studio-style-pastel = Pastel
studio-style-neon = Neon
studio-style-earthy = Earthy
studio-style-mono = One colour
studio-backdrop-grey = Grey
studio-backdrop-black = Black
studio-backdrop-white = White
studio-backdrop-dunes = Dunes
studio-backdrop-currents = Currents
studio-backdrop-shapes = Shapes
studio-lines-none = None
studio-lines-thin = Thin
studio-lines-bold = Bold
studio-ansi-black = Black
studio-ansi-red = Red
studio-ansi-green = Green
studio-ansi-yellow = Yellow
studio-ansi-blue = Blue
studio-ansi-magenta = Magenta
studio-ansi-cyan = Cyan
studio-ansi-white = White
# { $name } is one of the eight colours above.
studio-ansi-bright = Bright { $name }
# { $value } is a size.
studio-points = { $value } pt
# { $count } is how many values there are.
studio-fine-search-count = Search { $count } values
# { $count } is how many were set by hand.
studio-fine-reset-all = Reset All ({ $count })
# The line under the window's title: this appearance is worked out from the other one.
studio-follows-light = Follows Light
studio-follows-dark = Follows Dark

## Theme Studio: the settings, as the inspector and Undo name them
studio-undo-reset-all = Reset All Colours
studio-setting-background = Background
studio-setting-accent = Accent
studio-setting-text = Text
studio-setting-branch = Branch names
studio-setting-style = Style
studio-setting-contrast = Contrast
studio-setting-strength = Strength
studio-setting-corners = Corners
studio-setting-lines = Lines

## The font picker

# The groups of the list and the tags beside a family.
settings-fonts-source-custom = Custom
settings-fonts-source-installed = Installed
settings-fonts-recent = Recent
settings-fonts-monospace-tag = monospace

# { $query } is what was typed in the search field.
settings-fonts-no-matches = No font has these words in its name: “{ $query }”
settings-fonts-show-all-hint = Show all fonts to include proportional ones

# VoiceOver's label of the list.
settings-fonts-picker = Font list

# The preview under the list and what it says of the font.
settings-fonts-preview = Preview
settings-fonts-coverage = Glyphs this font draws itself
settings-fonts-falls-back = falls back to another font
settings-fonts-drawn = drawn by this font
settings-fonts-box-drawing = Box drawing
settings-fonts-powerline = Powerline
settings-fonts-nerd-icons = Nerd icons
settings-fonts-wide = Wide characters
settings-fonts-bold = Bold
settings-fonts-italic = Italic
settings-fonts-no-bold = No bold face: bold text will be drawn heavier by the system
settings-fonts-no-italic = No italic face: italic text will be slanted by the system

## The terminal view

terminal-accessibility-label = Terminal
terminal-accessibility-scrollback = Scrollback

# Context menu, over a finished command: selects what the command printed.
terminal-menu-select-output = Select Output

# The chip on a finished command that failed. { $code } is its exit code.
terminal-block-exit = exit { $code }

## What VoiceOver says of a command's block
spoken-block-prompt = prompt
spoken-block-running = running
spoken-block-finished = finished
spoken-block-empty = empty prompt

# { $code } is the command's exit code.
spoken-block-failed = failed with exit code { $code }

## The find bar
terminal-find-placeholder = Find
terminal-find-invalid = Not a valid pattern
terminal-find-no-results = No results

# { $at } is the number of the match in view, { $total } how many there are.
terminal-find-count = { $at } of { $total }

# The tooltips carry the keys the actions have.
terminal-find-previous = Previous match (⇧⌘G)
terminal-find-next = Next match (⌘G)
terminal-find-close = Close find (esc)
terminal-find-match-case = Match case
terminal-find-whole-word = Whole word
terminal-find-regex = Regular expression

## The minimap
terminal-minimap = Minimap

# The slider's value for VoiceOver. { $line } is the first line in view, { $total } how many lines there are.
terminal-minimap-value = line { $line } of { $total }

## Saving the output of a command
# The name of the file when the terminal has no title of its own.
terminal-export-default-name = Terminal

## A program asks to read the clipboard
terminal-clipboard-once = Allow once
terminal-clipboard-once-help = Give it the clipboard's text this time
terminal-clipboard-always = Always
terminal-clipboard-always-long = Always for this terminal
terminal-clipboard-always-help = Give it the clipboard whenever it asks, until this terminal closes
terminal-clipboard-deny = Deny
terminal-clipboard-deny-help = Give it nothing

## A terminal whose program has ended
terminal-exited-lost = This terminal ended unexpectedly

# { $shell } is the program's name, e.g. zsh.
terminal-exited = { $shell } exited

# { $shell } is the program's name, { $code } its exit code.
terminal-exited-code = { $shell } exited with code { $code }

terminal-exited-restart = Restart
terminal-exited-close = Close terminal
terminal-host-notice-dismiss = Dismiss

## Key caps, as VoiceOver says them (it reads the glyphs badly)
keycap-control = Control
keycap-option = Option
keycap-shift = Shift
keycap-command = Command
keycap-up-arrow = Up arrow
keycap-down-arrow = Down arrow
keycap-left-arrow = Left arrow
keycap-right-arrow = Right arrow
keycap-delete = Delete
keycap-return = Return
keycap-escape = Escape
keycap-tab = Tab
