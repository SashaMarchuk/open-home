## Why
After a resume Codex runs the session-start hook in its background server, which has no tab. The thread record of the tab was not written, so `park` and `close` refused every resumed Codex tab.

## What Changes
- HOME-600: `term.sh resume` writes the thread record of the Codex tab it opened.
- A newer thread that Codex's server made in the same folder (source `vscode`, as after `/new` in a resumed tab) counts as a newer thread, as a `cli` one does.

## Impact
- A Codex tab is refused after a Codex app starts a thread in the same folder, until it is resumed again.
- Claude Code tabs are unchanged.
