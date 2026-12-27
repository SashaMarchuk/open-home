## ADDED Requirements

### Requirement: HOME-600 A resumed Codex tab can be parked and closed
`term.sh resume` SHALL record the thread id, process and folder of the Codex tab it opened. `park` and `close` SHALL refuse a Codex tab whose record does not name its live process and its registered thread, or whose folder has a newer `cli` or `vscode` thread.

#### Scenario: Resumed tab
- **WHEN** `term.sh resume` opened a Codex tab and the tab is idle
- **THEN** `park` and `close` with `--adopt` work on it

#### Scenario: Another process
- **WHEN** the record names another process than the one on the tab
- **THEN** `park` and `close` exit 3 and nothing is typed

#### Scenario: New thread in the tab
- **WHEN** the owner starts a new thread with `/new` in a resumed tab
- **THEN** `park` and `close` exit 3 and nothing is typed
