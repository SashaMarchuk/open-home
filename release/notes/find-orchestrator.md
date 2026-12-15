bump: minor
### Added
- `term.sh orchestrator` finds a home's live orchestrator, also one resumed by hand in another tab, and says `none` only when it truly checked; `--claim` records the calling session as the orchestrator, and the orchestrate skill runs it at each session start (HOME-549, HOME-550).
### Fixed
- Workers reported "no live orchestrator" while it ran: the orchestrate skill now reaches another home's orchestrator only through that lookup, never through `survey` or tab titles.
