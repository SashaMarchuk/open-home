bump: minor
### Added
- Service sessions say when they start (`start:` in `services/<name>.md`): with the home, by hand, when needed after asking you, or on a schedule (`every 6h`, `daily 09:00`). `scripts/service plan` tells the orchestrator what is due (HOME-602, HOME-604).
- A service can run as a subagent or a cloud session instead of a terminal (`run:`, or `services.run` for all of them), so a home without the terminal helpers can have services too (HOME-603).
### Changed
- A service that does not start with the home reserves its tools only while its session is open. A service without a `start:` line works as before.
