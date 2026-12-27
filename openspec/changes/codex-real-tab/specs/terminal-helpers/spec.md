## ADDED Requirements

### Requirement: HOME-599 The input box of a real Codex tab is read
`term.sh` SHALL read Codex's input box when it is drawn between two rules and when it is drawn without them, and SHALL take a Codex question with options for a dialog, never for a box.

#### Scenario: Idle
- **WHEN** a Codex tab shows its placeholder between two rules
- **THEN** `state` prints `text`, `probe` prints `box=suggestion` and `send` types its message

#### Scenario: Draft
- **WHEN** the box between the rules holds two typed lines
- **THEN** both lines are read as the draft

#### Scenario: Folder trust
- **WHEN** Codex asks whether to trust the folder
- **THEN** `state` prints `dialog` and nothing is typed
