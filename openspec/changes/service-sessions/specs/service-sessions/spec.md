## ADDED Requirements

### Requirement: HOME-572 A home declares its service sessions
A home SHALL declare a service session with `<services.dir>/<name>.md`: a `function:` line, an optional `tools:` line (an extended regex on the whole tool name), an empty line and the brief. The start report SHALL name each service with its function and state to every session, tell the service session itself which one it is, and name a file it cannot use. Without `services.dir` every script and hook SHALL behave as before.

#### Scenario: Nothing declared
- **WHEN** `services.dir` is not set
- **THEN** the start report, the launch line of a tab and every tool call are unchanged

#### Scenario: After /clear
- **WHEN** a service session is cleared
- **THEN** the start report tells it again that it is that service and how many messages wait

### Requirement: HOME-573 One live session per service
`term.sh open --role service --name <name>` SHALL record the service on the registry entry and refuse with exit 3 while the entry that has that name runs, started a moment ago, or has its session id in another tab. A new session SHALL take the name from the old entry and close that entry as replaced; `resume`, `thaw`, `reopen` and `adopt` SHALL NOT bring a replaced session back.

#### Scenario: Reopen after a replacement
- **WHEN** a service session is lost, a new one is opened and `reopen --lost` runs
- **THEN** only the new session is live

### Requirement: HOME-574 Reserved tools
The PreToolUse hook SHALL refuse a reserved tool (the ask tool or an MCP tool) in every session but its service session and say how to send the work. The ask tool SHALL pass while no live session holds the service or the registry cannot be read; any other reserved tool SHALL stay refused then. Where service sessions cannot run (no terminal helpers, a cloud session, a Codex launch command, no jq) the hook SHALL refuse nothing and the start report SHALL say that the normal rules hold.

#### Scenario: The ask tool with its session down
- **WHEN** the session that owns the ask tool is not live and another session asks
- **THEN** the ask tool passes

### Requirement: HOME-575 Messages and answers
`service send` SHALL store a message before anything is typed. The service session SHALL be continued once at the end of its turn for each new message, and `service inbox` SHALL print every unanswered one, also after a crash. `service done` SHALL store the answer for the session that sent it, which reads it at the end of its turn, at its next start or with `service answers`, once; when that session no longer runs, `done` SHALL say so with exit 5 and keep the answer. `done` without a text SHALL close the message and tell nobody.

#### Scenario: The service session waits in its own dialog
- **WHEN** a message arrives while the service session has a dialog open
- **THEN** nothing is typed, and the session reads the message when that turn ends
