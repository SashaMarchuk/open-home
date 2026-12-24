bump: minor
### Added
- The `home-checks` and `home-sweep` workflows run on the runner named by the repository variable `HOME_RUNNER` (a JSON label list such as `["self-hosted", "linux"]`), so a home can use its own runner instead of GitHub-hosted minutes. Unset, they run on `ubuntu-latest` as before.
