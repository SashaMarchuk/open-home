## Why
`term.sh finished` called a working session `closable`, and `close` typed `/exit` into it. The session had written its final record, then got new work from the owner in its tab and started background agents. Two gaps let this through:
- The background check matched only "N shells" and "N background tasks" in the last 6 lines. Running subagents show "Waiting for N background agents to finish" above the box, and an agent list pushes the status line out of those 6 lines.
- A final record was taken as the end of the session. Nothing checked for work given after it.

The owner's rules for this fix: the status-line marker "← N agents" alone is no running work (it stays after the agents finish); closing a session that shows background work is very dangerous; the worker's own word that its work is done (its final record) is checked before any close.

## What Changes
- `bg_count` reads 15 lines and also counts "N background agents". A new `bg_agents` check: while it matches, `close` and `park` refuse before typing anything. "← N agents" alone is never matched.
- New check `post_final`, used by `finished` and by `close` right before `/exit` (Claude Code sessions with an issue). It reads when the final comment became final (its last edit), the session file and the session's transcript. Work after the final record is: a new prompt (not the owner's read word, not a command that starts no work such as `/exit` or `/login`), an answer other than the read word to a question asked since, an Agent tool call, an agent transcript written since, or a session file that says `busy`. `close` reads the transcript of the live session id. Verdict `keep:post-final`; anything it cannot read is `unsure:post-final`, never `closable`.
- The exit dialog ("Background work is running") was already handled by `exit_work`; it is unchanged.

## Impact
- `scripts/term/term.sh`, `scripts/tests/term.test.sh`, the orchestrate skill, HOME-570 and HOME-571.
- Test fixtures: a final comment now carries its time, and a finished tab has an idle session file and a transcript, as a real one does.
- No new key, nothing to do by hand.
