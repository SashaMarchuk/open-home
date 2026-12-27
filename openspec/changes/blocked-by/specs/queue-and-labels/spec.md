## MODIFIED Requirements

### Requirement: HOME-013 Dispatch from the queue
The orchestrator SHALL pick `status:ready` issues oldest first with one worker per issue, leaving out an issue that an open issue blocks, after checking open claims and live tabs so that no task gets two sessions.

#### Scenario: Issue already running
- **WHEN** a ready issue already has a live session for it
- **THEN** no second worker is launched for it

#### Scenario: Blocked by an open issue
- **WHEN** GitHub counts an open issue that blocks a ready one
- **THEN** no worker is launched for it until that issue closes

#### Scenario: Worker brief
- **WHEN** a worker is launched for an issue
- **THEN** its brief, in the configured file language, names the home repo, the issue, the record tool and the start, finish and question commands, and quotes the owner's words verbatim

## ADDED Requirements

### Requirement: HOME-597 Order between tasks
`scripts/home-log` SHALL set and remove GitHub's "blocked by" link between issues, of this repository or another, without a claim or a label change, and a repeated call SHALL change nothing. `scripts/home-status` SHALL show a ready issue with an open blocker as `waiting`.

#### Scenario: The blocker closes
- **WHEN** the last open issue that blocks a ready one is closed
- **THEN** `home-status` shows it as `ready`, with no other step

#### Scenario: A new task that waits
- **WHEN** `home-log new --blocked-by` names an issue that cannot be read
- **THEN** nothing is created

#### Scenario: Started all the same
- **WHEN** a run starts an issue that an open issue blocks
- **THEN** the claim holds and the blocker is named on stderr
