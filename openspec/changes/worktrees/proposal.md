## Why
Two workers in one repository shared one checkout. One switched the branch or left half a change, and the other committed it, tested it or lost its own.

## What Changes
- HOME-598: a worker that `term.sh open` starts in a code repository gets a git worktree of its own, on a branch of its own. `scripts/worktree` makes and removes one; `worktree.workers=off` or `--no-worktree` turns it off.
- Files git ignores are missing in a new worktree. The agents' local files are copied, and so is what `.worktreeinclude` lists.

## Settled points
- `.worktreeinclude` is the file Claude Code reads for its own worktrees, with gitignore patterns, so a repository says it once. Without the file no other ignored file is copied: it may be large or secret, and only the repository's owner knows which ones the work needs.
- A home is not split. Its registry, settings and scratch folder are in `.local/`, which a worktree would not have.
- The worktree is next to the repository, not inside it, so no search, build or instruction file of the main checkout reaches into it.
- `remove` never forces. The branch stays, so finished work is not lost with the folder.

## Impact
- A worker of a home that takes this release opens in `<repository>.worktrees/...`. A task that continues uncommitted work in the checkout needs `--no-worktree`.
