## Why
Sessions of a home stall when each one opens its own question dialog, and an outward act (a message, a post) is safest when one session does it. The owner wants a place to declare a separate, named session with one function, and every other session to know it and use it. The mechanism must stay generic: the base holds no such session, no tool name of a provider and no brief.

## What Changes
- `services.dir` in `home.config` turns it on. One file per service: its function, the tools only it may use, its brief.
- `scripts/service`: `send`, `inbox`, `done`, `answers`, and the hook that tells, refuses and delivers. Messages are files; a typed line only wakes an idle session.
- `term.sh`: role `service`. The registry entry is the one record of who the service is: one name sits on one entry, and the entry it left is closed as replaced.
- Rule 3 of the base block sends such work, questions too, to the service session.

## Decisions
- The registry entry, not a second record: the verbs that restart sessions read it already.
- A reserved tool stays refused while its session is down, because "only this session" is the point. The ask tool is the exception: a question must always have a way to the owner.
- The hook lets a tool pass when it cannot tell (an unreadable declaration), except a reserved MCP tool with an unreadable registry.
- No daemon, no service issue, no per-service switches, no ready briefs, no service outside a home.

## Impact
- `scripts/service`, `scripts/term/`, `scripts/hooks/session-start`, `close-signal`, `codex-pre-tool`, `templates/`, the orchestrate and restart skills, tests.
- By hand, only for a home that declares services: one PreToolUse line in `.claude/settings.json`.
