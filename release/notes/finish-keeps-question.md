bump: patch
### Changed
- A finished session whose issue keeps the owner label stays open: `term.sh close` refuses it and autoclose keeps it until the question is answered or cleared.
### Fixed
- `home-log finish` keeps an open question stored before it (`checkpoint --question`) or given with `finish --question`: the final comment still shows it and the closed issue keeps the owner label. Before, finish erased it, so a worker's question asked while the owner was away vanished from every owner view (HOME-005, HOME-017). `finish --clear-question` or the owner's answer removes it; `--release` still clears it.
- The owner views list such closed questions: session-start after the open ones, marked `(closed)`; `home-status` as `question #<n> <title> (closed)`; `home-sweep` as `SWEEP question-closed <repo>#<n>` (HOME-019).
### Security
- The orchestrator treats a comment on an issue with the owner label as the owner's answer only when the owner wrote it (the account the home uses, or an owner account the home's rules name); a comment by anyone else is never relayed or acted on (HOME-018).
