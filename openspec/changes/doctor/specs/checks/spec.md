## ADDED Requirements

### Requirement: HOME-594 The setup of a home can be checked
`scripts/doctor` SHALL check on this machine the tools, the home's settings and links, the hook wiring, the GitHub login, repository and labels, the terminal and the related homes. It SHALL print one line per check, a fix under each warning and failure, change nothing, and exit 1 when a check failed.

#### Scenario: A guard is not wired in
- **WHEN** the home's `.claude/settings.json` holds no entry for a hook of `templates/settings.json`, or one whose matcher leaves out a tool the template names
- **THEN** a `FAIL hooks:` line names the hook, its event and the tool, and the exit code is 1

#### Scenario: Optional parts
- **WHEN** the home declares no service sessions and the terminal helpers are off
- **THEN** the missing service hook and the missing terminal are no failure

#### Scenario: GitHub does not answer
- **WHEN** `gh` fails or does not answer within its time limit
- **THEN** that check fails with its fix and the other checks still run

#### Scenario: Not a home
- **WHEN** there is no `home.config`
- **THEN** it says so and exits 2
