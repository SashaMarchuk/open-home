## Why
A review of 1.31.1 and two evenings of use found gaps in how sessions are started, found and closed. The sweep took minutes in a home with many issues, so the start report showed "timed out" instead of its findings.

## What Changes
- HOME-615: a session is found by the id it was started with, and `resume` never starts a second process of it.
- HOME-616: `launch.env` refuses names that pick the home, the account or the program, before anything is made.
- HOME-617: a record written under another run id names its session, and `close` accepts it; a released run may claim its issue again.
- HOME-618: the sweep reads the comments of all issues in batches, and the start report shows the last complete sweep when a new one is slow.

## Impact
- `scripts/term/`, `scripts/home-log`, `scripts/home-sweep`, `scripts/hooks/session-start`.
- Nothing to do by hand. The sweep now reads every page of issues, so the first run may name closed issues it never reached before.
