bump: patch
### Changed
- `home-checks` no longer runs a second time for a pull request from the same repo: the push of its branch already checked the commit. Every push is still checked.
### Security
- A pull request from a fork never runs on the runner named by `HOME_RUNNER`; it uses GitHub-hosted `ubuntu-latest`.
