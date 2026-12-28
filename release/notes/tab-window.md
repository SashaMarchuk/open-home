bump: minor
### Added
- `term.sh open ... --where` prints the window a tab would open in and opens nothing. After each launch the tab's window is checked, and a wrong one is named on stderr (HOME-612).
### Changed
- A home with no window groups opens its tabs in a window of its own, named after the home, instead of the window in front (HOME-611).
### Fixed
- Tabs no longer open in a second or wrong window while other tabs open and close: the terminal is read in one consistent step, and a failed read stops the launch instead of counting as "no window" (HOME-609, HOME-610).
- A resumed Codex tab goes to its group's window, no longer to the window in front (HOME-611).
