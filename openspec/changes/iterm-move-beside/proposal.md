## Why
iTerm2 3.7.10 deprecates `App.async_move_session` in favour of `App.async_move_session_beside`, which names the side of the destination pane. The new call needs the iterm2 Python module 2.33 or later and an app with API protocol 1.25 or later. `iterm-layout.py move` used only the old call, whose `before` flag means the opposite in a horizontal split.

## What Changes
- `iterm-layout.py move` uses `async_move_session_beside` (side `right` for `v`, `below` for `h`) when the module has it and the app supports it.
- Otherwise it keeps the old call with the same arguments as before, so an older module or an older iTerm2 behaves exactly as today.
- No requirement changes: the pane still lands right of the destination (v) or under it (h).

## Impact
- `scripts/term/iterm-layout.py`, the iterm2 test stub, `scripts/tests/layout.test.sh`.
- No new key. A machine may upgrade the module of its `term.iterm_python` interpreter to 2.33 or later; nothing breaks if it does not.
