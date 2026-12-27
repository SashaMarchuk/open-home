## Why
A home's `DECISIONS.md`, `CLAUDE.md` and wiki are read by every session and are copied into code repos. Quoted words of people, attribution, dates and session ids in them carry private material and history, not the rule that holds. The base should record each decision as the final rule in professional English and give every home a way to check a change, or clean a repo, against that.

## What Changes
- HOME-021: the default `DECISIONS.md` entry is `Decision:` (the final rule, professional English) + `Source:` (the issue reference), with no `Quote:` or `Gloss:`. The file's own Entry format block still wins, so a home that keeps quotes keeps them.
- New HOME-552: the `repo-hygiene` skill (`SKILL.md` + `scan.sh`) ships in every home. `scan.sh` flags another script's letters, guillemets, `Quote:`/`Gloss:` lines, "verbatim", attribution and dating, session ids, home-folder paths and transcript files, in the staged diff or at HEAD. Names and private path fragments come from `hygiene.names` / `hygiene.private_paths` (or `HYGIENE_NAMES` / `HYGIENE_PRIVATE_PATHS`).
- `templates/DECISIONS.md`, the `decide` skill and the "Where things live" row follow the new format.

## Impact
- `.claude/skills/decide/`, `.claude/skills/repo-hygiene/` (new, `flows`), `templates/DECISIONS.md`, `templates/home.config`, `CLAUDE.md`, `README.md`, `base.manifest`, `scripts/tests/hygiene.test.sh`.
- Existing entries are not changed by the base. Nothing to do by hand.
