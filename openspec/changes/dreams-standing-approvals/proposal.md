## Why
Owners answer the same yes/no question again and again. Dreams reads those answers, but its run comment carried a `standing:` count that no step could fill.

## What Changes
- The `dreams` skill tallies the owner's yeses per action and offers a standing approval after three yeses in at least two sessions, with the same limits and no "no" between them.
- Only internal, reversible actions are offered. An external action is only suggested in the run comment; money, servers and production never appear.
- An offer is a question of its own on its own issue. The entry is written by the `decide` skill after the owner's yes, never by the Dreams pull request, because in some homes agents may merge pull requests.
- The run comment carries `tally:` lines, so yeses given weeks apart still add up although each run reads only new input.

## Impact
- `.claude/skills/dreams/SKILL.md`. No script, key or label changes.
