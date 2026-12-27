## Why
A home can be half set up without a word: a hook line missing from its own `.claude/settings.json`, git not running the commit check, a missing label, a login without access, a terminal the helpers cannot drive. Each shows only later, as work that failed or a guard that never ran.

## What Changes
- HOME-594: `scripts/doctor` checks the setup of this home on this machine, reads only, and names the fix for each problem. The `status` skill runs it on "doctor".
- `term.sh backend` prints the terminal new tabs open in, so nothing guesses it twice.
- README: the lines about the terminal and about decisions agree with 1.23.0 and 1.19.0.

## Settled points
- No guard stops a session from editing the hooks. A shell command walks around such a guard, and it would block `configure`, `base-update` and the owner's own settings. Changes to base files already show as drift; the unseen case, a hook that is not wired in, is what `doctor` reports.
- It is not run at session start: the report there stays short and fast.

## Impact
- New script only; no home has to do anything.
