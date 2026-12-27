## ADDED Requirements

### Requirement: HOME-570 Background agents keep a tab
`term.sh state`, `finished`, `close` and `park` SHALL treat "Waiting for N background agents to finish" and a status-line count of "N background agents", "N background tasks" or "N shells" in the last 15 non-blank screen lines as background work, and not such words in the prose of an answer, SHALL NOT treat the status-line marker "← N agents" alone as work, and `close` and `park` SHALL refuse with exit 3, typing nothing, while background agents run.

#### Scenario: Waiting for an agent
- **WHEN** a finished worker's screen shows "Waiting for 1 background agent to finish"
- **THEN** `finished` prints `keep:background` and `close` exits 3 and types nothing

#### Scenario: Only the marker
- **WHEN** the status line shows "← 2 agents" and no count of background work
- **THEN** that marker alone does not keep the tab

### Requirement: HOME-571 Work after the final record keeps a tab
For a Claude Code session, `term.sh finished` and `term.sh close` SHALL accept a final `home-log` comment as the session's end only while nothing came after it, from the second the comment became final on (its last edit: `home-log` edits its claim comment into the final one): no prompt in the session's transcript (the owner's read word and commands that start no work, such as `/exit` or `/login`, excepted), no answer other than the read word alone to a question asked since, no Agent tool call and no agent transcript written since, and a session file that does not say `busy`. `close` SHALL read the transcript of the session's live id. Work after it SHALL give `keep:post-final` and a refusal with exit 3; a time, session file or transcript that cannot be read SHALL give `unsure:post-final` and a refusal, never `closable`.

#### Scenario: New owner work after the final record
- **WHEN** the owner gives a finished session a new prompt in its tab
- **THEN** `finished` prints `keep:post-final`, and `close` exits 3, types nothing and the session runs on

#### Scenario: The read answer
- **WHEN** the only prompt after the final record is the owner's read word
- **THEN** the tab can still be `closable`

#### Scenario: Nothing to read
- **WHEN** the session has no transcript or session file, or the final comment has no readable time
- **THEN** `finished` prints `unsure:post-final` and `close` exits 3
