bump: minor
### Added
- `term.backend` (`iterm2`, `tmux`, `none`): where new tabs open. Unset: iTerm2 on macOS, else tmux, else none; with none, `open` says what to install and opens nothing (HOME-565).
- tmux as the terminal for any system and any terminal app: each window of the layout is one tmux session of the same name (`tmux attach -t '=General'`) (HOME-566).
- Linux and Windows (WSL): Linux ttys, `/proc` instead of macOS-only tools; `configure` turns the helpers on with tmux there (HOME-567).
- `scripts/term/TERMINALS.md`: which terminals work, and why the others are not driven directly.
