## ADDED Requirements

### Requirement: HOME-598 A worker has its own worktree
`term.sh open` SHALL start a worker for a folder in a git repository in a worktree of its own, on a branch of its own that starts from the default branch of `origin`, unless `worktree.workers=off` or `--no-worktree` is given. It SHALL copy the ignored local files of the agents and the ignored files `.worktreeinclude` lists, never over a file that is there. When the worktree cannot be made, nothing SHALL be opened.

#### Scenario: Two workers in one repository
- **WHEN** workers for issues 7 and 8 are opened in the same repository
- **THEN** each works in its own folder and branch, and the checkout keeps its branch and its uncommitted files

#### Scenario: Local instructions
- **WHEN** the repository holds a `CLAUDE.local.md` that git ignores
- **THEN** the worktree holds a copy of it

#### Scenario: The same issue again
- **WHEN** a second worker is opened for an issue whose worktree exists
- **THEN** it works in that worktree

#### Scenario: A home, or no repository
- **WHEN** the folder is a home, a worktree already, in no git repository, or holds nothing git tracks
- **THEN** the worker works in the folder itself

#### Scenario: Taking it away
- **WHEN** `scripts/worktree remove` is run while the worktree holds uncommitted work
- **THEN** it refuses and changes nothing
