## MODIFIED Requirements

### Requirement: HOME-008 The sweep reports and never repairs
`scripts/home-sweep` SHALL print one `SWEEP <kind> <repo>#<n> <detail>` line per finding of the kinds `closed-no-final`, `stale-claim`, `pr-no-final` and `delegated-child-closed`, add `needs-summary` to `closed-no-final` and `pr-no-final` issues, change nothing else, skip the delegated and base checks with `--same-repo`, and exit 0 when there is no `home.config` or on any network error, printing `SWEEP gh-failed <repo> <gh's first error line>` when it cannot read the issues. `sweep.stale_hours` set to 0 SHALL turn the stale-claim check off.

#### Scenario: Stale claim
- **WHEN** a `status:claimed` issue's active comment is older than `sweep.stale_hours` (default 24)
- **THEN** the sweep prints `SWEEP stale-claim` for it and leaves the claim untouched

#### Scenario: Stale check off
- **WHEN** `sweep.stale_hours` is 0
- **THEN** the sweep prints no `stale-claim` line

#### Scenario: Closed without a final comment
- **WHEN** a closed issue updated within `sweep.lookback_days` (default 14) has no final comment and is not labelled `dreams`
- **THEN** the sweep prints `SWEEP closed-no-final` and labels it `needs-summary`

#### Scenario: Daily run in CI
- **WHEN** the scheduled `home-sweep` workflow runs in a home
- **THEN** it runs the sweep with `--same-repo` and writes the findings to the job summary

#### Scenario: The workflow file changes
- **WHEN** a push changes the `home-sweep` workflow file
- **THEN** the workflow runs once on that push, as it does on its schedule

#### Scenario: gh not logged in
- **WHEN** `gh` cannot read the issues of the home
- **THEN** the sweep prints one `SWEEP gh-failed` line with gh's error and exits 0

### Requirement: HOME-009 Repair by the orchestrator
The orchestrator SHALL close each gap the sweep reports with `home-log finish`, using a pull request link when one holds the result, else a summary of at most ten lines from the local transcript, else the text "No transcript or PR found; nothing recorded.", and take a stale claim over only under HOME-551.

#### Scenario: Silence alone
- **WHEN** a claim is reported stale but its process still runs
- **THEN** the claim is left in place and the status says so

#### Scenario: Dead claim
- **WHEN** a stale claim passes every check of HOME-551
- **THEN** the orchestrator resumes it on its own account or releases it with the dead run's id

## ADDED Requirements

### Requirement: HOME-551 Taking over a stale claim
Only the home's orchestrator SHALL take a claim over (resume or release it); the sweep, workers and other homes SHALL only report it, except a session the owner names together with its issues. A takeover SHALL happen only when the claim's active comment is at least `sweep.stale_hours` old, the issue is the home's own and carries no owner label, the claim comment was written by the home's GitHub account, its `runner:` line names this machine and a terminal surface, the session it names has a registry entry recorded for this issue, and both its tab and its process are gone; a signal that cannot be read SHALL make the claim unknown, and an unknown claim SHALL never be taken over. A resume SHALL use only the account the session was first launched under; when the home's rules require another account or the account is not known, the orchestrator SHALL ask the owner instead. A release SHALL keep the dead run's id, resume line and last text in its text.

#### Scenario: A claim that waits on the owner
- **WHEN** a dead claim's issue carries the owner label
- **THEN** it is not taken over, because a release would clear the owner's question

#### Scenario: Another machine
- **WHEN** a stale claim's `runner:` line names another machine
- **THEN** the claim is unknown here, is reported and is not taken over

#### Scenario: A session that ended without its final record
- **WHEN** the sweep prints `stale-claim ... no active home-log comment`
- **THEN** no takeover happens; the `needs-summary` repair covers it

#### Scenario: Another account
- **WHEN** the home's rules require an account other than the one the dead session was first launched under
- **THEN** the orchestrator does not resume it and asks the owner, recommending a new session that reads the old transcript through a subagent's summary

#### Scenario: Recommendation off
- **WHEN** `rec.takeover` is off
- **THEN** the status names the dead claims and a takeover happens only on the owner's word
