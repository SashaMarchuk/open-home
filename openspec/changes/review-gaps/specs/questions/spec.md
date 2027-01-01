## ADDED Requirements

### Requirement: HOME-622 One bad part never stops the question check
When the model gives no usable answer for a part, `scripts/questions check` SHALL go on with the other parts, and stop only after two failed calls in a row. The next checks SHALL read words that were not tried yet first, and the failed part in smaller pieces, the last time each turn alone. A turn that failed 3 times SHALL be left out, with a line in the output and in the log. A call that brought no answer at all SHALL count as a try only when another call of the same check worked; until then the part is read after all others. One check SHALL make at most 10 model calls, one with `--days` at most 50.
An answer of the ask tool SHALL be left out as typed by a script only when `term.sh` typed the same text into a dialog in the 10 minutes before. A typed message SHALL be left out when `term.sh` typed the same text in the day before, from any home of the computer. A voice turn SHALL never be left out for that.

#### Scenario: The model never answers for one turn
- **WHEN** the model answers without a list each time a certain turn is in the part
- **THEN** later turns are read in the first check, and the third one leaves that turn out, says so and moves the time

#### Scenario: The model is down
- **WHEN** every call fails without an answer
- **THEN** nothing is left out, however often the check runs

#### Scenario: The same short word
- **WHEN** a script typed a word as a message and the owner gives the same word as an answer in the ask tool
- **THEN** the owner's answer is read
