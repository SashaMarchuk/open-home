bump: minor
### Added
- One layout for every home on a machine: the file `~/.config/open-home/term.conf` holds the groups, window titles, role windows and layouts (nothing else); when it exists, every home places tabs by it, so all homes agree (HOME-560).
### Fixed
- A tab opened in a folder no group names goes to its home's group, never into the window in front (HOME-561).
- Old place tags of other homes no longer pull tabs into the wrong window: one trust order for a tab's place, the same in every home (HOME-562).
- `regroup` from any home plans the same moves; a window keeps the place that holds most of its tabs and only the others move out (HOME-563).
- A misplaced tab never renames its window after its own place (HOME-564).
- With the machine's layout file, a freeze record goes to the home that froze the session.
