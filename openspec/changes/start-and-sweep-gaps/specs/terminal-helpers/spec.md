## ADDED Requirements

### Requirement: HOME-615 A session runs once
`term.sh` SHALL find a started session only by the id after `--session-id` or `--resume` (Codex: after `resume`) of a process, and SHALL refuse to resume a session while a process runs it.

#### Scenario: Another session's brief names the id
- **WHEN** the tab of a resumed session cannot be read back and another session's brief holds its id
- **THEN** the entry gets the tab of the resumed session, never the other one

#### Scenario: The session runs already
- **WHEN** `resume` is called for a session that runs in some tab
- **THEN** it opens nothing, exits 3 and names the process and the tab

#### Scenario: A tab was made and its session was not found
- **WHEN** `reopen` or `thaw` gets exit 5 from a launch
- **THEN** it says to look with `survey` first, and never that no tab was opened

### Requirement: HOME-616 launch.env never moves a session
`launch.env` SHALL refuse `HOME_ROOT`, `HOME`, `PATH`, `SHELL`, `CLAUDE_CONFIG_DIR`, `CODEX_HOME`, `GH_*`, `ANTHROPIC_*` and names that hold TOKEN, KEY or SECRET, and a refused value SHALL be named before a worktree or a registry entry is made.

#### Scenario: A mistake in the machine's layout file
- **WHEN** `launch.env` names `HOME_ROOT`
- **THEN** `open` exits 3 and leaves no worktree and no entry
