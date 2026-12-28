## ADDED Requirements

### Requirement: HOME-617 A record names its session
A claim made under a run id that is not the session's own SHALL name the session in its header and in its resume line, and `term.sh close` SHALL accept a final record that names the session of the tab. A released run SHALL be able to claim the open issue again under its own id. A repeated `finish` SHALL renew the time of the final record.

#### Scenario: Released and claimed again
- **WHEN** a run was released, another run finished the issue, the issue was opened again and the first run claims it
- **THEN** the claim and its `finish` succeed

### Requirement: HOME-618 The sweep fits the start report
`scripts/home-sweep` SHALL read the comments of all issues it judges in batches, SHALL print only `gh-failed` when a read of them failed, and SHALL not call a file the home added a drift. The start report SHALL wait at most 40 seconds: a slower sweep goes on in the background, and the report shows the findings of the last complete one with its time, or says that nothing is known yet.

#### Scenario: Comments cannot be read
- **WHEN** one batch fails
- **THEN** the sweep names the failure and reports no issue as finished or unfinished
