## Why
The terminal helpers drove iTerm2 on macOS only, plus detached tmux sessions. The owner wants the same behaviour on any terminal and any system, Windows and Linux included, and wants it to never break: where a terminal cannot do something, say so plainly (home#324). Research of 13 terminals (iTerm2, Terminal.app, tmux, WezTerm, kitty, Ghostty, Windows Terminal, GNOME Terminal, Konsole, Alacritty, zellij, Warp, VS Code) found that only iTerm2 and tmux can do every step safely: list tabs with their tty, open in a chosen window, read the screen, type single keys, and close. tmux runs inside every other terminal and on Linux and Windows (WSL), so it is the agnostic path.

## What Changes
- New HOME-565: `term.backend` (`iterm2`, `tmux`, `none`) picks where new tabs open; unset: iTerm2 on macOS when installed, else tmux when installed, else none. With none, `open` refuses with one line naming what to install.
- New HOME-566: with `term.backend=tmux`, each place (a group's window, a role's window) is one tmux session named after that window's name, and each session opens as a window of it; resume, reopen and thaw go back to it. Pane grids and `regroup` moves are iTerm2 only, and the docs say so.
- New HOME-567: Linux and WSL: ttys `pts/N` are accepted everywhere a tty is (`state`, `send`, `adopt`, `freeze`, the hooks); file names use `pts-N`; process folder, memory and uuid come from `/proc` when `lsof`, `memory_pressure` or `uuidgen` are missing; `ps -A` replaces the BSD-only `-ax`; iTerm2 is skipped where there is no AppleScript.
- Changed: `configure` turns the helpers on with tmux on any system (`term.backend=tmux`); `scripts/term/TERMINALS.md` lists each terminal, what works, and why the others are not driven directly.

## Impact
- `scripts/term/term.sh`, `freeze.sh`, `recover.sh`, `sessions.sh`, `scripts/hooks/close-signal`, `scripts/hooks/session-start`, `scripts/configure`, the configure skill, new `scripts/term/TERMINALS.md`, new `scripts/tests/backend.test.sh`.
- Nothing to do by hand.
