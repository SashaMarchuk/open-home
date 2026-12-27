## MODIFIED Requirements

### Requirement: HOME-021 Decisions are recorded as final rules and append-only
The `decide` skill SHALL append each owner decision to `DECISIONS.md` in the file's own entry format, by default `### <ID> — <title>` followed by plain `Decision:` (the final rule in professional English, with no quoted words, name, date, session id or local path), `Source:` (the issue reference), `Status:` and `Kind:` lines (and an optional `Supersedes:` line), with the next id in the file's own id family (the owner is asked which family when the file mixes several), and change an older entry only by setting its `Status:` line to `superseded-by <ID>`. A file whose Entry format block keeps `Quote:` lines SHALL be filled in that format.

#### Scenario: Default format
- **WHEN** a decision is recorded in a file whose Entry format block is the template's
- **THEN** the entry has a `Decision:` and a `Source:` line and no `Quote:` or `Gloss:` line

#### Scenario: A home that keeps quotes
- **WHEN** the file's Entry format block lists `Quote:` and `Gloss:`
- **THEN** the entry fills them as the block says

#### Scenario: Decision replaces an older one
- **WHEN** the owner reverses decision D4
- **THEN** a new entry is appended and only D4's `Status:` line changes

#### Scenario: Next id continues the file's family
- **WHEN** the last entry of `DECISIONS.md` is `### D23 — ...`
- **THEN** the new entry is `### D24 — ...`, and no `D-001` series is started

#### Scenario: Another family
- **WHEN** the file numbers its entries `X-D001`, `X-D002`, ...
- **THEN** the new entry continues that family with the same zero-padding

#### Scenario: A default is not a decision
- **WHEN** a session picks a default the owner did not choose
- **THEN** nothing is appended and the point goes to an owner issue instead

## ADDED Requirements

### Requirement: HOME-552 repo-hygiene scan
`.claude/skills/repo-hygiene/scan.sh <repo>` SHALL print, one per line with its signal label, the added lines of the staged diff (no paths) or the lines at HEAD (`--all` or paths) that hold letters of a script other than Latin, guillemets, a `Quote:`/`Gloss:` line, "verbatim" wording, attribution or dating of a decision, a session id, a home-folder path or a transcript file name. It SHALL name no person and no private path itself; names and path fragments to flag SHALL come from `hygiene.names` and `hygiene.private_paths` in the home's config or from `HYGIENE_NAMES` and `HYGIENE_PRIVATE_PATHS`. It SHALL change nothing.

#### Scenario: Clean English
- **WHEN** a line holds only English text, accented Latin letters or dashes
- **THEN** it is not printed

#### Scenario: A configured name
- **WHEN** `HYGIENE_NAMES=Olga` and a line says "Olga said yes"
- **THEN** it is printed as `[attribution]`; without the setting it is not
