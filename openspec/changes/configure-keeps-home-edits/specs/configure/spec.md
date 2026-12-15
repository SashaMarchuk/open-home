## MODIFIED Requirements

### Requirement: HOME-075 Base-only paths leave the home
In a git repo with a `base.manifest`, on a first run (while `HEAD` tracks no `home.config`), `scripts/configure` SHALL delete from the folder every `base-only` path that is still tracked, before any git step, name each one it removed, and drop them from the index in the git steps. In a home whose `HEAD` tracks `home.config`, it SHALL delete no file at a `base-only` path and SHALL name each such path it kept.

#### Scenario: Fresh clone of the base
- **WHEN** configure runs in a clone that still tracks `openspec/` and `README.md`
- **THEN** both are removed from the index and the folder, each is named in the output, and paths listed `flows` stay

#### Scenario: A configured home has its own openspec folder
- **WHEN** configure runs again in a home that has committed `home.config` and tracks its own `openspec/`
- **THEN** the folder stays tracked and on disk, and the output names it as kept

### Requirement: HOME-038 Idempotent setup
Running `scripts/configure` twice with the same answers SHALL produce the same files and rewrite a file only when its content changes. In a home whose `HEAD` tracks `home.config`, a run SHALL keep every line the home wrote by hand: a line of the home section the answers do not give stays after the line it followed and is named, a home-section line the template fills from the answers is replaced and named, a `home.config` key the answers leave out keeps its value, and a `home.config` key line configure does not write is kept and named.

#### Scenario: Second run
- **WHEN** configure runs again with unchanged answers
- **THEN** no file is reported as written

#### Scenario: Lines added by hand
- **WHEN** a configured home has a rule added by hand under its rules, a heading of its own, `units.dir=units` and a hand-set `sweep.stale_hours=12`, and configure runs again
- **THEN** each of them is still there, the kept lines are named in the output, and a third run writes nothing
