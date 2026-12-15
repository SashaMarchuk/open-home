bump: patch
### Fixed
- The session-start hook makes `.local/` on a fresh clone, so its sweep and due reports show, and says in one line when `gh` cannot read the home's issues (HOME-070).
- `scripts/home-sweep` prints `SWEEP gh-failed <repo> <error>` when it cannot read the issues, instead of an empty report (HOME-008).
- `scripts/checks/run` says when the boundary or private-value check was skipped because its file is not on this machine (HOME-066).
- `scripts/tests/gh.test.sh` passes inside a home too (it runs from its temporary folder).
- README: `term.sh regroup` moves tabs when `term.iterm_python` is set; the old line said it moves nothing.
### Changed
- The term test with 12 parallel writers prints what a writer without a tty or pid said, so the rare CI failure (home#153) names its cause.
