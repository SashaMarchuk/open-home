bump: minor
### Added
- Taking over a stale claim: only the orchestrator, only on this machine, never a claim that waits on the owner, both signals read with `term.sh reconcile --dry-run`, resume only on the session's own account, and a release keeps the dead run's record (HOME-551).
- Recommendation `takeover`: dead claims are taken over at session start without asking and named in the status. A home with no `rec.default` gets it on; `rec.takeover=off` turns it off.
### Changed
- `sweep.stale_hours` defaults to 24 and is also the age from which a takeover may happen; `0` turns both off (HOME-008). A home configured earlier keeps the value in its `home.config` (6): set it to 24 to follow the new default.
### Fixed
- The orchestrate text for a dead claim named `term.sh state` printing `gone`, which needs an open tab; the checks could never all hold at once.
