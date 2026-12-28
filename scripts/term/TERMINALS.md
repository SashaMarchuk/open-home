# Terminals and systems

`scripts/term/term.sh` opens, reads, types into and closes agent sessions in terminal tabs. It drives two terminals:

| Terminal | Where | What works |
|---|---|---|
| iTerm2 | macOS | Everything: tabs in named windows by group, pane grids, moving tabs between windows (`regroup`, needs `term.iterm_python`), names, reading and typing. |
| tmux | macOS, Linux, Windows through WSL, inside any terminal | Everything except pane grids and `regroup` moves: each place (a group's window, the orchestrators' window) is one tmux session named after that window, or by its group key when the title is not in Latin letters (`General`, `Brands`, `Orchestrators`); each session opens as a window of it. Attach with `tmux attach -t '=General'`. |

Which one opens new tabs: `term.backend` in each home's `.local/config`: `iterm2`, `tmux` or `none`. Unset: iTerm2 on macOS when it is installed, else tmux when it is installed, else none. With none, `open` refuses with one line that says what to install; nothing is opened.

Tabs of both kinds can live side by side: each tab is driven by the kind it is (a tmux pane's id starts with `tmux:`).

## Other terminals

These run tmux, so everything above works in them through `term.backend=tmux`. Driving their own tabs directly is not built, for the reasons below (checked at their documentation, 16.12.2026).

| Terminal | Why not driven directly |
|---|---|
| Terminal.app | No command for a new tab, a split or a move; typing is only "run a whole line", so the empty-box check cannot work. |
| kitty | Possible with `allow_remote_control` on, but its list has no tty, which every verb needs to find a session. Next candidate, once a launch records its own tty. |
| WezTerm | `cli list` has `tty_name`; a pane can only move into a new tab; no tags from the command line. Next candidate with kitty. |
| Windows Terminal | `wt -w <name> new-tab` opens in a named window, but it cannot list, read, type or close a tab. |
| GNOME Terminal, Ptyxis, Konsole, Ghostty, Alacritty, Warp, VS Code | Open-only, or no remote control at all. |

A terminal that cannot do something never gets a guess: the verb refuses with one line, and no session is closed and reopened to fake a move (that would lose a draft).

## On Linux and WSL

The scripts read processes from `/proc` when `lsof`, `memory_pressure` or `uuidgen` are missing, and accept Linux ttys (`pts/3`). Needed: bash, jq, git, gh, tmux. CI runs the whole test suite on Ubuntu.

## Tabs another launcher opens

`term.sh` tags the tabs it opens with their place, so every home on the machine puts the next tab in the right window. A tab another script opens has no tag: it counts by its folder (`term.group.<g>.cwd`), which is enough when that folder belongs to a group. When it does not, let the script print the tag in the new tab, before the program starts (`brands` stands for the group):

```bash
printf '\033]1337;SetUserVar=%s=%s\007' home_place "$(printf %s brands | base64)" home_place_by "$(printf %s explicit:brands | base64)"
```

Or run `scripts/term/term.sh adopt <tty> --group brands` after the tab opened. A launcher of your own should find its window by the sessions in it, never by the title (a title changes), and stop when the terminal cannot be read. `term.sh open <dir> --where` prints the window this home would use.
