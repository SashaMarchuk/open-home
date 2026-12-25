## ADDED Requirements

### Requirement: HOME-582 A stored question does not hold a tab
`term.sh finished` and `close` SHALL accept a finished run whose issue has open question comments; only an old one-line question in the run's own comment SHALL keep the tab. `term.sh park` SHALL not store the read question of a finished run.

#### Scenario: A finished worker with a stored question
- **WHEN** a worker stored a question, finished its issue and its box is empty
- **THEN** its tab is closable and the question stays on the issue

#### Scenario: A finished tab waits at the read question
- **WHEN** `term.sh park` runs on a finished run that asks whether its result was read
- **THEN** the session exits and no question is stored
