## MODIFIED Requirements

### Requirement: HOME-008 The sweep reports and never repairs
`scripts/home-sweep` SHALL print one `SWEEP <kind> <repo>#<n> <detail>` line per finding of the kinds `closed-no-final`, `stale-claim`, `pr-no-final` and `delegated-child-closed`, add `needs-summary` to `closed-no-final` and `pr-no-final` issues, change nothing else, skip the delegated and base checks with `--same-repo`, and exit 0 when there is no `home.config` or on any network error, printing `SWEEP gh-failed <repo> <gh's first error line>` when it cannot read the issues.

#### Scenario: Stale claim
- **WHEN** a `status:claimed` issue's active comment is older than `sweep.stale_hours` (default 6)
- **THEN** the sweep prints `SWEEP stale-claim` for it and leaves the claim untouched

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
