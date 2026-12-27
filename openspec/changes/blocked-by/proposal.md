## Why
When one task needs the result of another, the order stood only in the text of an issue. The queue did not read it, so a worker could start on a task that could not be done yet, or the task stayed out of the queue and was forgotten.

## What Changes
- HOME-597: `home-log depends` and `home-log new --blocked-by` set GitHub's own "blocked by" link. A ready issue with an open blocker is `waiting` in `home-status`, and the queue leaves it.
- The `orchestrate`, `task` and `status` skills use it by default.

## Settled points
- No new label: GitHub counts the open blockers, so a waiting issue is ready again by itself when the last one closes. `status:blocked` keeps its meaning: work that began and waits on something that is no issue.
- `start` names an open blocker and does not refuse: whoever starts the task may know better.

## Impact
- Issues without a link are shown and picked as before.
