## MODIFIED Requirements

### Requirement: HOME-605 One file shows every question of a home
`scripts/questions file` SHALL write `QUESTIONS.md` in the root of the home from the question comments: the active questions (to answer, to look at on a screen, put off) and the archive of answered ones, each with its title, context, recommendation and references, and on top what the file is, how to use it and when it was made. The comments SHALL stay the only record. The file SHALL be made again at session start, after `ask` and `answer`, and by `check`, and SHALL be ignored by git in every home: when git does not ignore it, the command SHALL print the count, write nothing, and say why.

#### Scenario: GitHub cannot be read
- **WHEN** the questions cannot be read
- **THEN** the command fails and the old file stays as it was

#### Scenario: An old answer
- **WHEN** a question was answered on an issue that is closed and not among the recently changed ones
- **THEN** it stands in the archive

#### Scenario: The home has its own file of that name
- **WHEN** `QUESTIONS.md` exists and was not made by this script
- **THEN** it is not changed and the command says so

### Requirement: HOME-607 A question answered in another chat is found
`scripts/questions check` SHALL compare the open questions with the owner's own words since the last complete check, in the sessions of the home's folders only, and mark each question that was or may be answered with the session, the time and a quote. It SHALL throw away a quote that is not in the named turn and a turn older than the question, SHALL call no model without an open question or new words, and SHALL never close a question. The time of the last check SHALL move only after a complete read. `--days N` SHALL read again and count what the hourly check missed.
With `questions.check=off` it SHALL call no model, `--days` included. One check SHALL run at a time in a home. It SHALL read only the questions of `questions.me` and those without `For`, and without `questions.me` only the latter. A typed message SHALL be marked unclear at most, and a text that `term.sh` typed SHALL be left out. A message longer than one model call SHALL be split, with a line in the log; a part that was read SHALL NOT be read again when a later one fails; one hourly check SHALL make at most 10 model calls. What the model returns SHALL be printed and stored on one line, without control characters and with limited length.

#### Scenario: Answered elsewhere
- **WHEN** the owner decided an open question in another session of the home
- **THEN** the question stays open, carries the mark with the quote in the list and in the file, and the session that reads the mark records the answer

#### Scenario: The model makes up a quote
- **WHEN** the quote is not in the owner's words of that turn
- **THEN** nothing is marked and the log names the reason

#### Scenario: A mark was wrong
- **WHEN** `scripts/questions dismiss <id>` was run
- **THEN** the mark goes and the same turn is not marked again

#### Scenario: The model fails
- **WHEN** the model does not answer or answers without a list
- **THEN** the command fails and the next check reads the same time again

#### Scenario: A brief says what the owner wants
- **WHEN** an agent's brief or a message typed by a script holds words that would answer a question
- **THEN** the question is not marked as answered

#### Scenario: Two checks at once
- **WHEN** a check starts while another one of the same home is running
- **THEN** it says so, calls no model and exits 0; a check whose process died blocks nothing

#### Scenario: A question for another person
- **WHEN** a question names a login other than `questions.me`
- **THEN** it is not compared with the words on this computer, and the output counts it as left out

### Requirement: HOME-608 An answer can name a chat turn
`home-log answer --source chat:<session>@<UTC time>` SHALL need a quote, SHALL be refused unless the owner said those words in that session at that time with the ask tool or by voice, in a folder of this home, and the question is for that person or for everybody, and SHALL take that time as the time of the answer.

#### Scenario: A newer answer exists
- **WHEN** the chat turn is older than the recorded answer
- **THEN** the older one is refused

#### Scenario: Typed words
- **WHEN** the words stand in a typed message
- **THEN** the answer is refused and the message says to confirm it with the owner in the ask tool
