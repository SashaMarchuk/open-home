## Why
Reviews of 1.31.3 found small gaps in the question check, in `term.sh` and in the start report. Two of them lost answers of the owner: one part without a usable answer stopped the check for good, and a short word a script had typed hid the same word of the owner for a day.

## What Changes
- HOME-619: the question check goes on past a part without a usable answer, leaves it out after 3 tries and says so; only what a script typed into a dialog can hide an answer of the ask tool; one record of typed texts for all homes of a computer; a limit for `--days`.
- HOME-620: `resume` finds a running session by its session file or thread record too; `launch.env` refuses by what a name does; the start report dates old findings.

## Not changed
- The limit of 10 model calls holds for one check, not for one hour: one check at a time runs, each goes on where the last one stopped, so the calls are bounded by what there is to read.
- An option a script picks in an ask dialog cannot be told from the owner's in the record. `term.sh` never picks one: it types only into the free-text row, which is on record.
- Other tools that type into tabs are not on record. Their text arrives as a typed message, which is unclear at most and never proof.

## Impact
- `scripts/lib/question-check`, `scripts/questions`, `scripts/term/term.sh`, `scripts/hooks/session-start`.
- Nothing to do by hand.
