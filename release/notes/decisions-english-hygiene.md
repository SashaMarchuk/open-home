bump: minor
### Added
- The `repo-hygiene` skill: `scan.sh` flags quoted words, attribution, session ids, private paths and text in another script in a staged change or a whole repo, and the skill says how to clean a repo of them. Optional `hygiene.names` and `hygiene.private_paths` add names and paths to flag (HOME-552).
### Changed
- The `decide` skill and `templates/DECISIONS.md` record a decision as `Decision:` (the final rule in professional English) and `Source:` (the issue), with no `Quote:` or `Gloss:`. A `DECISIONS.md` whose own Entry format keeps quotes still gets them (HOME-021).
