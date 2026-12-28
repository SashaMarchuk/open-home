## ADDED Requirements

### Requirement: HOME-613 Variables for launched sessions
`term.sh` SHALL export the `NAME=value` pairs of `launch.env` (separated by commas) in each tab it opens, resumes, reopens or thaws, before the command of the tab starts. It SHALL read the key from `.local/config`, else from the machine's layout file, never from `home.config`; an empty value in `.local/config` SHALL set nothing. It SHALL refuse with exit 3, and open nothing, when a name or a value has another shape. The recorded resume command SHALL NOT hold the variables.

#### Scenario: One line for every home
- **WHEN** only the machine's layout file holds `launch.env=NAME=0`
- **THEN** a tab opened from any home has `NAME=0` before its session starts

#### Scenario: A value with shell syntax
- **WHEN** a value in `launch.env` holds a character such as `;` or `$`
- **THEN** open exits 3 and no tab is opened
