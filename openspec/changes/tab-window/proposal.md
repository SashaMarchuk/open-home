## Why
Tabs kept opening in the wrong window after two fixes. The cause: `term.sh` read the tabs by position ("item 5 of every tab of item 3 of every window"). When any tab opens, closes or moves during the read, iTerm2 answers -1719. `open` took the failed read for "this place has no window" and opened a second one. Measured on a real terminal while tabs opened and closed in one window: 13 of 17 reads failed.
Three more ways led to the window in front without a word: a home with no groups, a resumed Codex tab, and a pane to split that had closed meanwhile.

## What Changes
- New HOME-609: one consistent read of the tabs; a session is addressed by its own id, never by its position.
- New HOME-610: a failed read never chooses a window. `open` and `resume` stop, `reopen` and `thaw` skip that session, `regroup` plans nothing.
- New HOME-611: a tab with no place opens in a window of the home's own. Replaces the current-window rule of HOME-305 and HOME-544.
- New HOME-612: `open --where`, and a check of the tab's window after each launch.

## Impact
- `scripts/term/*.sh`, the fake backend, the placement, layout, sessions and recover tests, `scripts/term/TERMINALS.md`, README.
- Nothing to do by hand. A home with no `term.groups` now gets a window of its own for its tabs.
