bump: minor
### Added
- Service sessions: a home can declare separate, named sessions with one function each (`services.dir`, one `services/<name>.md` each), and every other session is told their names and functions at start and gives them that work with `scripts/service send`; the answer comes back to the sender. Without the setting nothing changes (HOME-572, HOME-575).
- A tool a service session reserves (`tools:`; the ask tool or MCP tools) is refused in every other session, with the way to send the work. The ask tool passes while its session is not live (HOME-574).
- `term.sh open <home> --role service --name <name>` opens one; a name has one live session, and a replaced session is not resumed, thawed or adopted. Two share a tab by default (HOME-573).
### Changed
- `term.sh resume` reads the entry again under the registry lock, so two resumes of one session at the same moment open one tab (HOME-573).
- A home that wants service sessions adds the `AskUserQuestion|mcp__.*` entry of `templates/settings.json` to its `.claude/settings.json`; a home that does not needs nothing (HOME-574).
