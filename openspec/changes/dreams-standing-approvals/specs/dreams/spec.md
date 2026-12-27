## MODIFIED Requirements

### Requirement: HOME-043 Standing Dreams issue
Each Dreams run SHALL record itself on one open issue labelled `dreams`, which is created once when absent, carries no status label, is skipped by the queue, the status report and the closed-issue sweep, and stays open after each run's final comment.

#### Scenario: First run
- **WHEN** no open issue labelled `dreams` exists
- **THEN** one is created with the label `dreams` and no `status:` label

#### Scenario: Run comment
- **WHEN** a run read something
- **THEN** it writes one final comment with `read-until: <UTC ISO>`, `result: <PR link | no findings>`, `facts: <shown>/<saved>`, `standing: <offered>/<accepted>`, `used: <n>`, `revoke-candidates: <n>` and one `tally:` line per action counted and not offered yet, and the issue stays open

## ADDED Requirements

### Requirement: HOME-586 Standing approvals are offered, never written
Dreams SHALL offer a standing approval only for an internal, reversible action the owner approved at least three times in at least two sessions with the same limits and no refusal in between, as one question on its own issue (the ask tool in an attended run), and SHALL never write the entry itself; only the owner's yes to that question lets the `decide` skill record it.

#### Scenario: Three yeses in one session
- **WHEN** the owner approved the same action three times in a single session
- **THEN** nothing is offered and the count is kept in a `tally:` line

#### Scenario: Yeses in different weeks
- **WHEN** the newest run comment holds two yeses for an action and this run reads a third one in another session
- **THEN** the action is offered

#### Scenario: The same answer is seen again
- **WHEN** a session read before continues, or an answer stands both in a transcript and in an issue comment
- **THEN** an answer given before the watermark is not counted again, and the one in two places counts once

#### Scenario: A no in between
- **WHEN** the owner refused, edited or undid the action between two yeses
- **THEN** its count starts again at zero

#### Scenario: External action
- **WHEN** the repeated yeses are for a message, a post, an invitation or a push to a repository that is not the home's own
- **THEN** the run comment holds a `suggested:` line and no question is asked

#### Scenario: Money or servers
- **WHEN** the repeated yeses are about money, servers or production
- **THEN** the action is neither offered nor suggested

#### Scenario: The Dreams pull request is merged
- **WHEN** an agent or the owner merges the Dreams pull request
- **THEN** no standing approval becomes active by that merge
