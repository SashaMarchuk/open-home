## ADDED Requirements

### Requirement: HOME-614 What a script types is on record
`term.sh` SHALL write a time and a hash, never the text, to `.local/typed.log` for each message, dialog answer and brief it puts into a session.

#### Scenario: A message to another session
- **WHEN** `term.sh send` types a text into a tab
- **THEN** the log holds the time and the hash of that text, and no word of it
