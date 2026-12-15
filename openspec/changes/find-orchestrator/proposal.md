## Why
Twice a worker reported that its home had no live orchestrator while the orchestrator was running. The worker read `term.sh survey`, which lists every session in a folder but not which one is the orchestrator. The orchestrator had been resumed by hand in a new tab, so its registry entry was marked lost and `survey --json` showed it with no role. No command answered "which session is this home's orchestrator", so each worker guessed.

## What Changes
- New HOME-549: `term.sh orchestrator` prints the live session of this home's orchestrator (`<tty> <pid> <session id> <title>`). It joins the open registry entries with role orchestrator and this home's folder to the live tabs on the session id, not on the recorded tty, so a session resumed by hand in another tab is still found. With none live it prints `none` (exit 1) and lists the live sessions in the folder that no entry names. Tabs or processes that cannot be read give exit 3, never `none`; `none` needs two reads in a row. Read only.
- New HOME-550: `term.sh orchestrator --claim` records the calling session as this home's orchestrator, typing nothing (an adopted entry with role orchestrator, named `Orchestrator · <home>` when its title is generic). It refuses a tab registered with another role and a session outside the home's folder. The orchestrate skill runs it once per session.
- The orchestrate skill (section 7 step 2, and relays of the owner's answers) reaches another home's orchestrator only through `HOME_ROOT=<that home> scripts/term/term.sh orchestrator` (this home's own helper, never the other home's scripts), and never decides from `survey`, a tab title or an agent list.

## Impact
- `scripts/term/recover.sh` (the verb, `adopt_row` takes a role), `scripts/term/term.sh` (dispatch, header), the orchestrate skill, `scripts/tests/recover.test.sh`.
- Nothing to do by hand. A home whose orchestrator runs without a registry entry gets one at its next session start, or now with `term.sh orchestrator --claim` from that session, or `term.sh adopt <tty>` for a lost entry.
