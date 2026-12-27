bump: minor
### Added
- `scripts/worktree`: a git worktree for one worker, with the ignored files it needs: the agents' local files, and what the repository's `.worktreeinclude` lists (HOME-598).
### Changed
- A worker opened in a code repository works in its own worktree, `<repository>.worktrees/<home folder>-<issue>`, on a new branch. Turn it off with `worktree.workers=off`, or for one worker with `term.sh open ... --no-worktree` (HOME-598).
