bump: patch
### Fixed
- Codex tabs: a tab that `term.sh resume` opened can be parked and closed again. After a resume Codex runs the session-start hook in its background server, with no tab, so the tab's thread id was not recorded; `resume` now records it. A tab with no matching record is still refused, and so is a resumed tab after `/new` (HOME-600).
