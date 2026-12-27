## ADDED Requirements

### Requirement: HOME-560 One layout for every home on a machine
`term.sh` SHALL read the placement keys (`term.groups`, `term.group.*`, `term.layout`, `term.role.<r>.window`, `term.role.<r>.layout`, `term.role.<r>.first`) only from the machine's layout file (`$TERM_SH_MACHINE_CONF`, else `${XDG_CONFIG_HOME:-$HOME/.config}/open-home/term.conf`) when that file exists, and every other key from `.local/config` as before. Without the file it SHALL read `.local/config` only.

#### Scenario: A home's own groups under a machine file
- **WHEN** the machine file names the group brands for a folder and the home's `.local/config` names a group "mine" for it
- **THEN** a tab opened there is placed in brands, and `--group mine` is refused as an unknown group

### Requirement: HOME-561 A home's own fallback group
With the machine's layout file, a tab a home opens in a folder no group names, when classify gives none, SHALL be placed in the group of that home's own folder (`group_from: home`). It SHALL never open in the window in front because no group was found.

#### Scenario: A worker of a brand home
- **WHEN** family-home opens a worker in a folder no group names, the orchestrators' window is in front, and family-home's folder is in the brands group
- **THEN** the tab opens in the brands window, never in the orchestrators' window

### Requirement: HOME-562 One trust order for a tab's place
Every home SHALL place a live tab by the same order: its own registry entry; else a tag that names a role's window or whose mark (`user.home_place_by`) is `explicit:<that tag>`; else the group of the tab's folder; else, for its own tabs, its home's group; else the tab is not sure. A tag without that mark SHALL decide nothing by itself. Another home's tab in a home's own folder, with no tag that speaks, SHALL be not sure. Only sure tabs SHALL count when a window is chosen, and only the home that registered a tab SHALL write its tag. It SHALL mark each tag whose place it knows (from `--group`, classify, a folder or its own group; not the general fallback), and `orchestrator --claim` SHALL correct a tag left by an earlier session of the tab; `adopt` SHALL write no tag.

#### Scenario: Old tags
- **WHEN** three tabs in brand folders carry the plain tag "general" and one home worker sits in another window
- **THEN** a new home worker joins that worker's window

### Requirement: HOME-563 Every home plans the same moves
A window that holds a sure tab of a role's window (the orchestrators') SHALL belong to that role: no group's tab SHALL open in it or stay in it. Otherwise a window SHALL belong to the place with the most of its sure tabs (no owner on a tie). `regroup` SHALL send each place's tabs to a window that holds only that place's sure tabs, else to the window that place owns, else to the window with most of its tabs, a tie to the lowest window id; a tab of a place that does not own its target window SHALL go to a new window. `open`, `resume`, `reopen` and `thaw` SHALL pick a place's window by the same rule, so a new tab opens where `regroup` would put it. Run from any home with the same machine file, `regroup --all --dry-run` SHALL print the same moves.

#### Scenario: Three homes, one stray tab
- **WHEN** a family worker sits in the general window among two home workers
- **THEN** regroup from the home, from family-home and from a third home each plans only that worker's move, back to the brands window

#### Scenario: A worker in the orchestrators' window
- **WHEN** one orchestrator and one worker of a group share a window
- **THEN** regroup moves the worker out, the orchestrator stays, and a new worker of that group opens elsewhere

### Requirement: HOME-564 A misplaced tab never renames a window
A launch and `term.sh names` SHALL never set a window's title after a place when that window holds sure tabs of another place.

#### Scenario: A home worker in the brands window
- **WHEN** a home worker sits in the window named Brands among brand workers
- **THEN** `names` leaves that window named Brands
