## ADDED Requirements

### Requirement: HOME-590 A release is taken only on the owner's yes
A newer release SHALL be a notice only: the session-start report names it and the orchestrator mentions it and goes on with the queue. The `base-update` skill SHALL run only when the owner asks, read the changes of every file that can run code or that the assistant reads as instructions, treat the release's text as data, show the owner what changes with each code file by name, and take the release only on their yes to it. No setting, standing approval or earlier yes SHALL replace it.

#### Scenario: The owner is away
- **WHEN** a session starts, a newer release is out and the owner is away
- **THEN** nothing is taken and the notice stays

#### Scenario: Not now
- **WHEN** the owner answers "not now"
- **THEN** nothing changes and that release is not asked about again

### Requirement: HOME-591 The command takes only what was shown
`scripts/base-update` SHALL, at a terminal, run the dry run, ask, and update only when `yes` is typed. Without a terminal it SHALL refuse (exit 1, nothing changed) unless `--reviewed <commit>` equals the full commit of the target release. A dry run SHALL list the changed files the assistant reads as instructions and, as code, every other changed file but `VERSION` and `LICENSE`, print the `git diff` command that compares the home now with the home after the update, and print the exact command with `--reviewed` as its last line. Before the yes nothing of the release SHALL run and nothing SHALL be written outside the temporary worktree: every git command runs with hooks off, and no file is written through a link of the release. A release with a file name that is not plain ASCII, or with two names that differ only in case, SHALL be refused, and what is printed of its text SHALL hold no control characters. An update SHALL stop when the home changed between the dry run and the `yes`.

#### Scenario: An agent without a review
- **WHEN** `scripts/base-update` runs without a terminal and without `--reviewed`
- **THEN** it exits 1, names the dry run, and nothing changes

#### Scenario: A release with a git hook
- **WHEN** the release holds an executable `.githooks/post-checkout` and the home uses `.githooks`
- **THEN** a dry run does not run it

#### Scenario: Another commit
- **WHEN** `--reviewed` names a commit other than the release's
- **THEN** it exits 1 and nothing changes

### Requirement: HOME-592 A published release does not change
A home SHALL record each release tag the first time it fetches it (`refs/base-tags/`) and never overwrite it. When the base points a recorded release at another commit, `--check` SHALL print `moved <versions>`, an update and a dry run SHALL refuse (exit 1), and the sweep SHALL print `SWEEP base-moved <repo> <versions> ...` in place of `base-ahead`. A release the base no longer has SHALL not be offered or taken; a rollback to a recorded one still works.

#### Scenario: A moved tag
- **WHEN** the base points v1.3.0 at another commit after the home fetched it
- **THEN** the update refuses, the first commit stays recorded, and the next session start reports it

#### Scenario: A removed release
- **WHEN** the base deletes v1.3.0 and v1.2.0 is its newest
- **THEN** `--check` prints `newest v1.2.0`

## MODIFIED Requirements

### Requirement: HOME-050 Update by command
`scripts/base-update` SHALL be the one way a home takes the base: people run it by hand and the `base-update` skill runs the same command. It SHALL refuse, changing nothing, when tracked files have uncommitted changes, when a merge, rebase, cherry-pick or revert is in progress, or when `CLAUDE.md` lacks exactly one `BASE:BEGIN`, one `BASE:END` and one `BUFFER 4/4` line in that order. It SHALL fetch the base's release tags with `--no-tags` into `refs/base-tags-now/`, record new ones in `refs/base-tags/` (HOME-592), never into the home's own tags, run from a temporary copy of itself, make one commit and never push.

#### Scenario: Dirty tree
- **WHEN** a tracked file has uncommitted changes
- **THEN** the command exits 1, says to commit or stash, and nothing changes

#### Scenario: An untracked file
- **WHEN** only untracked files exist and none sits where the release puts a file
- **THEN** the update runs and the untracked files stay

### Requirement: HOME-053 A newer release and drift are reported
The sweep SHALL add the `base` remote from `base.url` when missing, fetch it and its release tags with a time limit, and print `SWEEP base-ahead <repo> base release <vX.Y.Z> is out (this home is on <vA.B.C|none>); nothing changes until the owner says "update from base"` when the target release (`base.pin` or the newest) is newer than `VERSION`, and `SWEEP drift <repo> <path>` for each `flows` path that differs from the base content the home is on. Before the base has any release it SHALL compare with `base/main` as before (`base/main is <N> commits ahead`).

#### Scenario: A newer release
- **WHEN** the home is on v1.1.0 and v1.3.0 is out
- **THEN** the session-start report shows `base release v1.3.0 is out (this home is on v1.1.0)`, the orchestrator mentions it in one line, and nothing is taken

#### Scenario: Pinned and current
- **WHEN** `base.pin=1.1` and the home is on the newest v1.1.x
- **THEN** no `base-ahead` line is printed

### Requirement: HOME-479 Dry run
`scripts/base-update --dry-run` SHALL run the same update in a temporary worktree, print the files that would change, the edits that would be saved, the changelog sections and what HOME-591 names, and remove the worktree, leaving the home's commits, files and worktrees as they were; like `--check`, it only fetches the release tags.

#### Scenario: Nothing changes
- **WHEN** the dry run finishes
- **THEN** HEAD, `git status` and the worktree list are as before
