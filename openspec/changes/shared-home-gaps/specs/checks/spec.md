## MODIFIED Requirements

### Requirement: HOME-066 Secrets and personal values
The checks SHALL fail on a secret found by a secret scanner when one is installed and on every hit of the personal-value patterns: tokens, card numbers passing the Luhn check, IBANs passing mod 97, phone numbers, document numbers, the private literals of `guard.private_values` and the terms of `guard.boundary_terms`. In a home, when the file of `guard.boundary_terms` or of `guard.private_values` is not on this machine, the checks SHALL print `checks: boundary check skipped` or `checks: private-value check skipped` and not fail on it.

#### Scenario: Link with an id
- **WHEN** a file holds a URL whose path contains a long number
- **THEN** the URL is removed before the value patterns run and it passes

#### Scenario: Card number
- **WHEN** a tracked file holds a card number that passes the Luhn check
- **THEN** the checks fail and the hit is printed masked

#### Scenario: No terms file on this machine
- **WHEN** the checks run in a home on a machine without the `guard.boundary_terms` file
- **THEN** they print `checks: boundary check skipped` and their result does not depend on it

### Requirement: HOME-070 Session-start report
The session-start hook SHALL print a short report of open owner questions, sweep findings, the limits mode and verdict and a due Dreams run, set `core.hooksPath=.githooks` whenever it holds another value, make `.local/` when it is missing, print one `gh: cannot read the issues of <repo>` line when reading the owner questions fails, and always exit 0.

#### Scenario: Slow network
- **WHEN** the sweep does not finish within 40 seconds
- **THEN** it is stopped, the report says `sweep: timed out` and the session starts

#### Scenario: Outside a home
- **WHEN** the repo has no `home.config`
- **THEN** the hook prints nothing

#### Scenario: Fresh clone
- **WHEN** the home has no `.local/` folder
- **THEN** the hook makes it and the sweep findings are written and shown

#### Scenario: gh not logged in
- **WHEN** `gh` cannot read the home's issues
- **THEN** the report says so in one `gh: cannot read the issues of <repo>` line
