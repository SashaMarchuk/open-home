## Why
Some settings of a session are environment variables that must be set before it starts. Example: Claude Code opens the owner's browser when a session publishes a new artifact, unless `CLAUDE_CODE_ARTIFACT_AUTO_OPEN=0`. A home had no place for such a variable except the owner's global settings, which a home never changes.

## What Changes
- New HOME-613: `launch.env`, exported in every tab `term.sh` opens, resumes, reopens or thaws. One line in the machine's layout file serves every home.

## Impact
- `scripts/term/term.sh`, `scripts/tests/term.test.sh`, README.
- Nothing to do by hand; without the key nothing changes. Sessions already running keep their environment until they are resumed.
