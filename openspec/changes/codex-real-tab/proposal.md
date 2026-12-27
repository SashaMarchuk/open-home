## Why
Control of Codex tabs was tested on a fake terminal only. On a real tab Codex 0.180 draws its input box between two rules, which the reader did not know: `state` said `shell` for an idle session, and `send` waited until its time was over. The question about folder trust was not seen as a dialog.

## What Changes
- HOME-599: the box between rules is read for Codex as well, and the trust question is a dialog. The older form without rules is still read.
- README: what was checked on a real Codex tab, and the gap that is left.

## Impact
- Claude Code tabs are read as before.
