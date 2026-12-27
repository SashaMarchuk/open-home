## ADDED Requirements

### Requirement: HOME-565 The terminal is chosen, or refused plainly
`term.sh open` SHALL open new tabs in the terminal `term.backend` names (`iterm2`, `tmux`); unset, in iTerm2 on macOS when it is installed, else in tmux when it is installed. With `none`, or with neither found, it SHALL refuse with exit 3 and one line that names what to install, opening nothing. An unknown value SHALL be noted and the terminal detected.

#### Scenario: No terminal to drive
- **WHEN** `term.backend=none`
- **THEN** `open` exits 3, says to install tmux or use iTerm2, and no tab exists

### Requirement: HOME-566 tmux sessions by place
With `term.backend=tmux`, `open` SHALL open each session as a window of the tmux session named after its place's window name (letters, digits, `-` and `_` only; a name with non-ASCII letters: the place's key instead), creating that tmux session when it does not exist, and SHALL print how to attach. `resume`, `reopen` and `thaw` SHALL return a session to its place's tmux session. `open --tmux` SHALL keep opening a detached session of its own.

#### Scenario: Two places
- **WHEN** two sessions of the group titled "Group One" and one of the group titled "S&F" open
- **THEN** the first two are windows of the tmux session `Group-One` and the third of `S-F`

### Requirement: HOME-567 Linux and WSL
Every place that takes or checks a tty SHALL accept `ttyNNN`, `ttysNNN` and `pts/N`; a tty in a file name SHALL be written with `-` for `/`. Process folders, free memory and new ids SHALL come from `/proc` when `lsof`, `memory_pressure` or `uuidgen` are missing, and the iTerm2 steps SHALL be skipped where there is no `osascript`.

#### Scenario: A Linux tty
- **WHEN** `term.sh state pts/3` runs and no tab is on it
- **THEN** it exits 4 (no such tab), not 2 (not a tty)
