## Why
`term.sh orchestrator --claim` printed "jq: Argument list too long" once for each tab. The process list stood in front of a function call, so the shell put it into the environment of every program the survey ran. Arguments and environment share one limit (1 MB on macOS); with many sessions and long briefs the list passed it, and each tab's line was lost without an error.

## What Changes
- HOME-621: no list of processes, tabs or rows is passed as an argument or in the environment; a lost line is an error.

## Impact
- `scripts/term/sessions.sh`, `scripts/term/recover.sh`, `scripts/term/freeze.sh`, `scripts/term/term.sh`. Nothing to do by hand.
- The `command` of a row in `survey --json` holds at most 30000 characters, and so does the command an adopted tab is recognised by. Only a model or session id that stands behind a longer brief is not read from the row.
