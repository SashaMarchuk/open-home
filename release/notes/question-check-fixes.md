bump: patch
### Changed
- `home-log answer --source chat:` takes only what the owner said with the ask tool or by voice, in a session of this home's folders, and only for the person asked. Typed words are refused: in the record an agent's typing looks the same as the owner's. The check marks them as unclear at most (HOME-607, HOME-608).
- In a home where questions name a person (`For`), the check reads only those of `questions.me` and those without a name (HOME-607).
### Fixed
- `questions.check=off` holds for every `scripts/questions check`, `--days` too (HOME-607).
- Two checks at the same time no longer pay twice or mark twice (HOME-607).
- One very large message no longer stops the check for good; parts that were read are not paid for again, and one hourly check makes at most 10 model calls (HOME-607).
- An answer of the model can no longer imitate the script's own output (HOME-607).
- `QUESTIONS.md` is written only when git ignores it (HOME-605).
- `term.sh` keeps a time and a hash of what it types in `.local/typed.log`, so the check leaves it out (HOME-614).
