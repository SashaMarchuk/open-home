## 1. Build
- [x] 1.1 `scripts/configure`: base-only paths deleted only while `HEAD` tracks no `home.config`; kept and named after
- [x] 1.2 `scripts/configure`: hand-written home-section lines and `home.config` lines kept and named; unanswered keys keep their value
- [x] 1.3 Tests: a configured home with its own `openspec/`, a hand rule, an own heading, `units.dir`, a hand `guard.extra` and hand values runs configure again; nothing is lost and a third run writes nothing; they fail on the old code
- [x] 1.4 Checked on scratch copies of five real homes: no line of `home.config` or `CLAUDE.md` lost
