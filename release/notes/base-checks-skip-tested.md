bump: patch
### Changed
- Base only: `base-checks` skips the tests when it already passed on the same files (a merge without other changes, a release tag), and a newer push to a branch stops the older run.
