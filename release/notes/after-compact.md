bump: minor
### Added
- After a compaction a session is told to read the rules, its skill and its own issue again. A worker in a code folder gets this too (HOME-595).
- `CLAUDE.local.md` and `AGENTS.local.md` count the same for every agent: the start report names the one the running agent does not read by itself (HOME-596). In a home made earlier, add both names to `.gitignore` before you use them.
### Changed
- After a compaction the start report no longer runs its GitHub reads again.
- Codex: one new hook entry (`clear|compact`). It runs after you trust it once with `/hooks`; the entries you trusted stay as they are.
