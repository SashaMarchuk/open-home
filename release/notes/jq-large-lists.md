bump: patch
### Fixed
- `term.sh orchestrator` no longer prints "jq: Argument list too long" and no longer loses tabs when many or long command lines run: the process list is not passed on to every program any more, and a freeze hands its rows over on stdin (HOME-621).
- A tab whose line cannot be made is an error, never left out of the survey without a word (HOME-621).
