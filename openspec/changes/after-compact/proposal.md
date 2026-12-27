## Why
A long session is compacted: its text becomes a summary. In a home the whole start report ran again then, with its slow GitHub reads, and said nothing about the rules. A worker in a code folder got nothing: that folder does not load the home's `CLAUDE.md`, so after a compaction only the summary of its brief was left. In Codex no hook ran at all.

## What Changes
- HOME-595: after a compaction, session-start prints a short text that brings the rules back: which files to read again and which issue the session holds. It reads nothing from GitHub.
- `term.sh` gives a worker in a folder that is no home the same hook, for a compaction only.
- Codex: a second SessionStart entry for `clear|compact`. The first entry stays as it is, because Codex trusts each entry by its content, and a changed one stops running until it is trusted again.
- HOME-596: `CLAUDE.local.md` and `AGENTS.local.md` count the same. The start report names the ones the running agent does not read by itself; after a compaction they get no line of their own.

## Impact
- A home that uses Codex trusts one new hook once with `/hooks`. Until then everything works as before.
- A home made earlier adds the two local file names to its own `.gitignore` when it uses them.
