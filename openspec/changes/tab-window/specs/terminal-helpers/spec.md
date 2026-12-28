## ADDED Requirements

### Requirement: HOME-609 One consistent read of the tabs
`term.sh` SHALL read the ids, ttys and windows of all iTerm2 sessions in whole-list calls, SHALL use the list only when two reads of it are equal, and SHALL read again when they differ. It SHALL address a session by its own id, never by its position alone. When no consistent read succeeds, the read SHALL fail; it SHALL NOT return a part of the list.

#### Scenario: Tabs open and close during the read
- **WHEN** other tabs open and close while `term.sh` reads the tabs
- **THEN** the read returns every session that stays open, each with its own window

### Requirement: HOME-610 A failed read never chooses a window
When the tabs, their place tags or the process list cannot be read, `open` and `resume` SHALL open nothing, say why and exit 4; `reopen` and `thaw` SHALL report that session as failed and leave it to be tried again; `regroup` SHALL plan nothing and exit 4; `survey --json` SHALL exit 4. A failed read SHALL never count as "this place has no window" or as "no tabs".

#### Scenario: The tabs cannot be read
- **WHEN** a place has a window, and every read of the tabs fails
- **THEN** `open` exits 4 and no tab or window opens

#### Scenario: The first reads fail
- **WHEN** two reads fail and the third works
- **THEN** the tab opens in the window of its place

### Requirement: HOME-611 Never the window in front
A session with no group and no role window SHALL open in a window of its home's own: the one that holds this home's other tabs without a place, else a new one, named after the home; `open` SHALL say so on stderr. No launch SHALL use the window in front because nothing else was found. A pane to split that closed meanwhile SHALL be replaced by a tab in the window it was in; a window that closed meanwhile SHALL fail the launch.

#### Scenario: A home with no groups
- **WHEN** a home without `term.groups` opens two workers and another window is in front
- **THEN** the first opens a new window named after the home, the second joins it, and the window in front is not used

#### Scenario: Two homes with no groups
- **WHEN** two homes without `term.groups` open workers on one machine
- **THEN** each home's workers are in a window of that home

#### Scenario: A window renamed by hand
- **WHEN** the owner renames a group's window and a tab of that group opens
- **THEN** it opens in that window: a title never decides

### Requirement: HOME-612 The window is shown before and checked after a launch
`term.sh open ... --where` SHALL print the place, the window the tab would open in and why, and open nothing. After each launch (`open`, `resume`, `reopen`, `thaw`) `term.sh` SHALL read the tabs again and write one line with `WRONG WINDOW`, the tab, its window and the right window to stderr when they differ. It SHALL move nothing. When no window of the tab's place was open and a new one was made, it SHALL say so on stderr, after the result line.

#### Scenario: A tab in the wrong window
- **WHEN** a launched tab is in another window than the one its place belongs to
- **THEN** stderr names the tab and both windows

### Requirement: HOME-613 A tab that was made is never reported as not opened
When a tab was created but cannot be read back, `term.sh` SHALL look for it by the session id in its command line and go on with it. When it is not found, the launch SHALL exit 5 and say that a tab may exist and must be looked for first. A read of a terminal that does not answer SHALL end at its first timeout, and every AppleScript SHALL be stopped after `TERM_SH_OSA_WAIT` seconds (default 120). `open --where` SHALL run no command that may ask a model.

#### Scenario: The tab list stays unstable after the tab was made
- **WHEN** the tab was created and every read after it fails for a while
- **THEN** one tab exists, the registry names it, and no message asks to run the launch again

## MODIFIED Requirements

### Requirement: HOME-305 The window of a group
`term.sh open` SHALL put a tab of a group in the window holding most live tabs of that group, else in the window cached in `.local/windows.json` while it exists and holds no other group's tab, else in a new window that it caches; with no `term.groups` and no `--group`, HOME-611 applies.

### Requirement: HOME-544 A session without a place
A session opened with no group and no role window SHALL open in its home's own window (HOME-611) and be tagged `general`. Its grid SHALL be a tab of `general` panes there, never the calling session's tab of another place.
