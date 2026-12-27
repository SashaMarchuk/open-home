## Why
After a reboot, an orchestrator entry can stay open (not marked lost) on a dead tab, tty and PID. `term.sh orchestrator --claim` called `adopt_row` directly, without the reconcile pass that `term.sh adopt` runs first. So `--claim` said "recorded open on <tty>" and exited 3. The lookup still found the session through the session-id join, so workers were not affected. Only the status line said "not recorded".

## What Changes
- `orchestrator --claim` runs `reconcile_pass 0` before it reads the caller's tab, as `adopt` does. The dead entry is marked lost, and the claim then takes it over into the live tab.
- The `LOST` lines go to stderr, so stdout keeps only the orchestrator lines.
- HOME-550 (in the open `find-orchestrator` change) gets this rule and an "After a reboot" scenario.

## Impact
- `scripts/term/recover.sh`, the usage line in `scripts/term/term.sh`, `scripts/tests/recover.test.sh`.
- One test fixture changes: the registered worker's entry now names the process it runs (`match`), as a real entry does. Before, it named a session id that the fake process did not carry, so a reconcile pass rightly saw it as lost.
- No new key, nothing to do by hand.
