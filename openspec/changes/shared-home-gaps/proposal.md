## Why
A fresh clone and a machine without the owner's private files or GitHub login gave reports that looked fine but were not. Found by the shared-home audit (home#33, items 2, 3, 6, 7).
- On a fresh clone there is no `.local/`, so the session-start hook could not write its due and sweep reports ("No such file or directory") and showed neither.
- When `gh` was not logged in or offline, the session-start report showed no questions and the sweep printed nothing and exited 0: an empty report read as "nothing to do".
- Without the files of `guard.boundary_terms` and `guard.private_values` (any second machine, and CI) the checks skipped those two checks without a word, so a green run read as boundary-checked.
- The gh stub test "no repo must fail" passed only in the base: inside a home the stub found `repo=` in the home's `home.config` above the folder.

## What Changes
- HOME-070: the session-start hook makes `.local/` when it is missing, and prints one `gh: cannot read the issues of <repo> ...` line when reading the questions fails.
- HOME-008: the sweep prints `SWEEP gh-failed <repo> <gh's first error line>` when it cannot read the issues; it still exits 0.
- HOME-066: in a home, the checks print `boundary check skipped` and `private-value check skipped` when the file is not on this machine; they still pass.
- `scripts/tests/gh.test.sh` runs from its temporary folder.

## Impact
- `scripts/hooks/session-start`, `scripts/home-sweep`, `scripts/checks/run`, `scripts/tests/gh.test.sh`, `scripts/tests/run.sh`.
- No new key, no new dependency. The pre-commit hook prints the two "skipped" lines on a machine without the files.
