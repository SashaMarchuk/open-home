## Why
A home had service sessions of one kind: a terminal that the orchestrator opens at every start. An owner also needs some that open only by hand, some offered when the work calls for them, and some at set times. Not every owner works in terminals.

## What Changes
- HOME-602: `start:` in a declaration says when the service starts: with the home, by hand, after asking the owner, or on a schedule. `scripts/service plan` prints what to do for each.
- HOME-603: `run:` (default `services.run`, then `terminal`) says what it runs in: a terminal, a subagent or a cloud session.
- HOME-604: the orchestrator watches the schedules with its own timer.

## Settled points
- One mechanism: the declaration files, the registry and the messages of HOME-572 to HOME-575 stay. A declaration without the new lines works as before.
- No daemon. A schedule holds while the orchestrator runs; what it missed gives one start.
- Messages and reserved tools need a process on this machine to tell one session from another. A subagent shares its parent's process and a cloud session has none here, so both take their work in the brief and report back.
- A service nobody may ever open must not block a tool for good, so only one that starts with the home reserves its tools while it is down.

## Impact
- None for a home that declares nothing, or whose declarations have no new line.
