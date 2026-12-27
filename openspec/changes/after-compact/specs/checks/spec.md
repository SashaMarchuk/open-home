## ADDED Requirements

### Requirement: HOME-595 Rules come back after a compaction
When a session's context was compacted, the session-start hook SHALL print which files hold the rules, that they are to be read again before the next step, and the issues this session claimed and has not finished. It SHALL call GitHub for nothing in this case. A Claude Code session that `term.sh` starts in a folder that is no home SHALL get the same text from the home that started it.

#### Scenario: Orchestrator
- **WHEN** a session in the home is compacted
- **THEN** it sees the path of the home's `CLAUDE.md`, and no sweep runs

#### Scenario: Worker in a code folder
- **WHEN** a worker that claimed issue 7 is compacted in a folder without `home.config`
- **THEN** it sees the path of the home's `CLAUDE.md` and issue 7

#### Scenario: Another home
- **WHEN** the session runs in a folder with its own `home.config`
- **THEN** that home's own hook answers, and nothing is printed twice

### Requirement: HOME-596 Local rule files count the same
The session-start report SHALL name each of `CLAUDE.local.md` and `AGENTS.local.md` that exists in the home and that the running agent does not read by itself, and say that both count the same for every agent.

#### Scenario: Codex
- **WHEN** a Codex session starts in a home that holds `CLAUDE.local.md`
- **THEN** the report tells it to read and follow that file
