bump: patch
### Changed
- `term.sh` keeps the times and hashes of what it types in one file for all homes of a computer (`typed.log` next to `term.conf`), so the question check also leaves out what a home typed that this one does not name (HOME-619).
- `scripts/questions check --days N` makes at most 50 model calls; the next one goes on from there (HOME-619).
### Fixed
- A part of the chats for which the model gives no usable answer no longer stops the question check for good. What comes after it is read at once; the part is read again in smaller pieces, and after 3 tries its turns are left out, with a line in the output and in the log (HOME-619).
- The owner's own short answer in the ask tool is no longer ignored because a script typed the same word elsewhere that day (HOME-619).
- `term.sh resume` also finds a running session that was started without its id on the command line, and a Codex one with an option before the id (HOME-620).
- `launch.env` takes limits such as `CLAUDE_CODE_MAX_OUTPUT_TOKENS=64000`, and refuses names that run code at the start or change the provider, such as `BASH_ENV`, `ZDOTDIR` and `CLAUDE_CODE_USE_BEDROCK` (HOME-620).
- After a failed sweep the start report says from when the findings it shows are (HOME-620).
- The real tmux test passes in a repository with a long path (HOME-620).
