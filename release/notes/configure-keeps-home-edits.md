bump: patch
### Fixed
- `scripts/configure` run again in a configured home keeps what the home wrote by hand and names it: rules and headings of its own in the home section of `CLAUDE.md`, `home.config` keys the answers do not set (such as `units.dir`) and hand-set values of keys the answers leave out (HOME-038).
- `scripts/configure` deletes base-only paths only on a first run; in a configured home it keeps a file of the home's own there (a root `openspec/`, for example) and names it (HOME-075).
