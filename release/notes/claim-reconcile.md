bump: patch
### Fixed
- `term.sh orchestrator --claim` marks dead entries lost first, as `term.sh adopt` does. After a reboot it no longer exits 3 on the orchestrator's own entry left open on a dead tab; the entry follows the live tab (HOME-550).
