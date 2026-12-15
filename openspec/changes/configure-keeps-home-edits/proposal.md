## Why
Running `scripts/configure` again in a home that is set up already lost what the home had written by hand, without a word. The home section of `CLAUDE.md` was rebuilt from the answers and kept only the Standing approvals list, so a rule added by hand was gone. `home.config` was rebuilt from the template and the answers, so a key the answers do not hold (`units.dir`, a home's own key, a `homes.*` line added later) was gone, and a hand-set value of a key the answers leave out went back to its default. The same re-run also deleted a home's own file at a `base-only` path (a root `openspec/` folder), although `base-update` keeps such a file and `scripts/checks/run` only reports it.

## What Changes
- HOME-075: base-only paths are deleted only on a first run, while `HEAD` tracks no `home.config` (a fresh clone, or a run again before the first commit). In a home configured already they are kept and named; `scripts/checks/run` still reports them (HOME-067), so the names stay free.
- HOME-038: a second run keeps what the home wrote by hand. A home-section line the answers do not give is kept after the line it followed and named; a line the template fills in from the answers (owner, domain, boundary) is replaced and named. A `home.config` key the answers leave out keeps its value; a line configure does not write is kept and named (`homes.*`, `guard.extra` and `rec.*` lines in their own block, any other key at the end). A third run writes nothing.

## Impact
- `scripts/configure`; `scripts/tests/configure.test.sh` (a configured home runs configure again).
- A line removed from the answers now stays in `home.config` or the home section; it is named on each run and deleted by hand. No new key, no new dependency.
