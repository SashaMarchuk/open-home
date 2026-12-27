bump: minor
### Added
- Order between tasks: `home-log depends <n> --blocked-by <m>` and `home-log new --blocked-by <m>` set GitHub's own "blocked by" link, also to an issue of another repository. The queue leaves such a task and `home-status` shows it as `waiting` until the other issue closes (HOME-597).
