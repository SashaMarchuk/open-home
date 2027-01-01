## ADDED Requirements

### Requirement: HOME-621 The survey holds every tab, however long the process list is
The size of the process list or of one command line SHALL NOT change which tabs `term.sh` sees. When the line of a tab cannot be made, the survey SHALL exit 4 and name the tab, and `orchestrator` SHALL exit 3, never print `none`.

#### Scenario: A large process list
- **WHEN** the process list is larger than the system's limit for arguments and environment
- **THEN** `orchestrator --claim` records the session, prints no error, and the survey lists every tab
