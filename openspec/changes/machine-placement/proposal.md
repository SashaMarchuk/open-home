## Why
On 16.12 new worker tabs opened by `term.sh open` landed in the wrong windows: two family and one studio worker in the orchestrators' window, three home workers in the window of the brand homes (home#324). Four causes, all in the base:
1. A home with no group for a folder opened the tab in whatever window was in front.
2. Each home's fallback group "general" was written as a tab tag that every home reads, so all homes' unplaced workers counted as one group.
3. A group's window was the one with most tabs tagged with it at that moment, so it flipped as tabs opened and closed.
4. Each launch renamed the window it landed in, so a misplaced tab renamed a window of another kind.
Each home also kept its own copy of the groups in `.local/config`, with different contents, so no two homes agreed on the layout, and `regroup` in two homes planned opposite moves.

## What Changes
- New HOME-560: the machine's layout file `${XDG_CONFIG_HOME:-~/.config}/open-home/term.conf`. When it exists, the placement keys (`term.groups`, `term.group.*`, `term.layout`, `term.role.<r>.window|layout|first`) come from it only, the same for every home on the machine; other keys are read from `.local/config` first, then from it. No file: nothing changes.
- New HOME-561: with that file, a tab a home opens in a folder no group names goes to the group of that home's own folder (a family worker to the brands group), never to a shared "general" and never into the window in front.
- New HOME-562: one trust order for a tab's place, the same in every home: this home's own registry entry; a tag that names a role's window or carries the mark `explicit:<place>` (set by `--group` or classify); the group of its folder; for this home's own tabs, its home's group. A plain tag (written from a folder) decides nothing by itself; another home's tab in a home's own folder is placed only by its own home. Only tabs whose place is sure count when a window is chosen.
- New HOME-563: a window that holds an orchestrator belongs to the orchestrators' role. Otherwise the window of a place is the one where that place holds a strict majority of the sure tabs, else the one with most of its tabs, a tie to the lowest window id. `regroup` moves only the tabs of the other places out of a window, so every home plans the same moves.
- New HOME-564: a launch never renames a window that holds sure tabs of another place.
- Changed: with the machine's layout file, a freeze record goes to the home that froze the session (a group may hold several homes' sessions).

## Impact
- `scripts/term/term.sh`, `scripts/term/sessions.sh`, `scripts/term/recover.sh`, the fake backend, the new `scripts/tests/placement.test.sh`, `scripts/tests/run.sh` (tests read the machine's layout file from a scratch folder only).
- Nothing to do by hand for one home per machine. Several homes on one machine: write their shared layout into the machine's layout file once (README, "Several homes on one machine").
