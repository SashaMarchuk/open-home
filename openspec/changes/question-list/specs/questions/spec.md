## MODIFIED Requirements

### Requirement: HOME-017 A question waits on the issue when the owner is away
`home-log ask <n> --file <file>` SHALL store each question of the file as its own comment on the issue and set the owner label; `home-log checkpoint <n> --question <text>` and `finish --question` SHALL store a question without context the same way. A question SHALL stay open through `finish`, a release and a takeover, also on a closed issue, until it is answered or dropped. `--clear-question` SHALL drop only the open questions of that run. The owner label SHALL be on while the issue has an open question.

#### Scenario: Owner away
- **WHEN** a worker cannot proceed without the owner and the owner is not present
- **THEN** the question is a comment on the issue, the issue carries the owner label and the run is parked

#### Scenario: The worker finishes after storing its question
- **WHEN** a run with an open question runs `finish <n>` or is released
- **THEN** the question stays open and the issue keeps the owner label

#### Scenario: A question posted while the last one is answered
- **WHEN** a new question is posted between the last answer and the removal of the label
- **THEN** the label is on again at the end

### Requirement: HOME-018 Answered questions are relayed
A session that learns the owner's answer SHALL record it with `home-log answer` in the same turn, wherever it was given, and never take a comment by anyone else as an answer. The answer SHALL go back by the printed `NEXT` line: a live run is told "look at issue #n" and nothing else; a parked issue becomes ready once no question that stops its work is open, and only the queue resumes its run or starts a new one; an issue nobody works on is made ready or closed, as the caller chose.

#### Scenario: Answer on the phone
- **WHEN** the owner answers in an issue comment
- **THEN** the answer is recorded with that comment as its source, and the owning session is told to look at the issue

#### Scenario: One of two stopping questions is answered
- **WHEN** a parked run has two questions that stop it and one is answered
- **THEN** the issue stays parked

#### Scenario: A resumed run
- **WHEN** a parked run whose question was answered is resumed
- **THEN** its first message tells it to read the answer on the issue

### Requirement: HOME-019 Open questions at session start
The session-start hook SHALL print one line with the counts of open, stopping, put off and not picked up questions of this home, one count line per child home, each interview not collected yet and each question not sent to GitHub. A part cut off by its time limit SHALL be named, never shown as zero. `scripts/home-status` SHALL list an issue with the owner label as a `question` line, a closed one marked `(closed)`, and `scripts/home-sweep` SHALL print `SWEEP question-closed <repo>#<n>` for a recently closed one.

#### Scenario: Child home has a question
- **WHEN** a child home has open questions
- **THEN** the report shows their number under that child's name and no text of them

#### Scenario: GitHub does not answer in time
- **WHEN** the questions cannot be read within the time limit
- **THEN** the report says the check did not finish

### Requirement: HOME-080 A question is asked, never only written
A session SHALL ask the owner only through the ask tool, or, with the owner away or a question that can wait, store it with `home-log ask <n> --file <file>`, adding `--park` when the work cannot go on without the answer, and SHALL never leave a question only in its final message. A worker in a home whose `questions.worker_away` is `continue` SHALL, where a reversible default exists, take it, name it under `Meanwhile` and keep going (HOME-148).

#### Scenario: The owner is away
- **WHEN** a session needs the owner's decision to go on and the owner is not present
- **THEN** it stores the question with `--park` and stops

#### Scenario: The question can wait
- **WHEN** the owner says "later" or nothing waits for the answer now
- **THEN** the question is stored without `--park`

#### Scenario: A worker in a home set to continue
- **WHEN** a reversible default exists and `questions.worker_away` is `continue`
- **THEN** the worker takes the default, stores the question with `Meanwhile` and keeps going

#### Scenario: A free and reversible choice
- **WHEN** the recommended option is free and reversible
- **THEN** the session takes it, says so, and asks nothing

### Requirement: HOME-134 No issue closes over an open question
Before closing an issue, the orchestrator SHALL answer, drop or store with `home-log ask` every open question of the owner on it.

#### Scenario: Resumed sessions stopped at questions
- **WHEN** the orchestrator is about to close an issue while sessions on it still wait on questions of the owner
- **THEN** each of those questions is answered, dropped or stored on the issue first

### Requirement: HOME-148 Owner away: the worker asks nothing
Every worker brief SHALL carry the owner-away line that the home's `questions.worker_away` gives: with `park` (the default, and the meaning of an unset key or any other value) the worker stores the question with `home-log ask --park` and stops; with `continue` it takes the reversible default, names it under `Meanwhile`, stores the question with `home-log ask` and keeps going.

#### Scenario: A night run
- **WHEN** a worker in a home with `questions.worker_away=continue` meets a choice for the owner while the owner is away
- **THEN** it takes the reversible default and the question is stored on its issue

#### Scenario: The key is not set
- **WHEN** neither `home.config` nor `.local/config` holds `questions.worker_away`
- **THEN** the brief carries the `park` line

### Requirement: HOME-149 Owner away: waiting steps are stored before the final
When the owner is away, the orchestrator SHALL store every decision or step that waits for the owner with `home-log ask` before its final message, and put one a worker will hit in that worker's brief.

#### Scenario: A night run ends with steps for the owner
- **WHEN** an unattended run ends with a decision only the owner can take
- **THEN** that decision is a question on an issue, not only a line in the final message

## ADDED Requirements

### Requirement: HOME-576 A question can be answered without its page
`home-log ask` SHALL refuse a question without `Context`, `Question` (one line, at most 200 characters) or `Recommend`, naming the field and posting nothing, also when one of several questions in the file fails. It SHALL refuse a personal value and an issue of another home.

#### Scenario: One of three questions has no recommendation
- **WHEN** a file with three questions misses `Recommend` in the second
- **THEN** nothing is posted and the second question and the field are named

### Requirement: HOME-577 Storing a question is safe to repeat
The same text that is still open on the issue SHALL give its existing id. When GitHub fails at any step, the file SHALL be kept in `.local/unsent/` and the retry command printed; the retry SHALL finish the missing steps without a second comment. The same text after an answer or a drop SHALL be a new question, with the old end printed.

#### Scenario: GitHub fails after the comment
- **WHEN** the question was posted and parking failed
- **THEN** the printed retry parks the run and the issue holds one question

### Requirement: HOME-578 An answer is a record of its own
`home-log answer` SHALL write a comment that points to the question and never edit one. With several answers the one said last SHALL count; an older one that arrives late SHALL be refused, as is an answer to a dropped or replaced question. The same source again SHALL write nothing.

#### Scenario: Two writers at once
- **WHEN** one session records an answer while another puts the question off
- **THEN** the answer is still on the issue

### Requirement: HOME-579 An answer names its source
An answer SHALL name the ask tool, a comment, a turn of a voice interview, a review page or a pasted text. For a comment, its author SHALL be the person the question is for, else an owner of the home, and it SHALL name the question or hold the quoted words. For a voice turn, the quoted words SHALL be found in the owner's own turns on this computer. A quote SHALL not be posted.

#### Scenario: The interviewer's words
- **WHEN** the quote is in a turn of the interviewer and not of the owner
- **THEN** the answer is refused

### Requirement: HOME-580 Put off, never lost
A question the owner skips or puts off without a date SHALL stay in the interview and move to the end of its order. One put off to a date or a condition SHALL be left out of the interview until then and stay visible in the list. Age and silence SHALL never close a question.

#### Scenario: Skipped twice
- **WHEN** the owner skips a question in one interview
- **THEN** the next interview asks the questions the owner has not heard first

### Requirement: HOME-583 One current list per home
`scripts/questions list` SHALL read the open questions from GitHub each time: those on issues with the owner label, open or closed, and on the 50 issues updated last. It SHALL mark a question that stops work, has no context, is older than a comment without a marker or than the closing of its issue, or lost its label, and hide none. Questions for a login other than `questions.me` SHALL stand last under their own heading, and the count line SHALL give their number and logins. When GitHub cannot be read it SHALL fail and never print an empty list.

#### Scenario: Nothing ran for weeks
- **WHEN** the owner opens the list in a home where no session ran for weeks
- **THEN** it shows every open question as it stands on GitHub now

#### Scenario: A lost label
- **WHEN** a question's issue was updated lately and lost the owner label
- **THEN** the question is listed with `label missing`

#### Scenario: Several questions of one run, some for another login
- **WHEN** one run stored three questions on one issue, open or closed, and two name a login other than `questions.me`
- **THEN** all three are listed, and answering one leaves the other two

### Requirement: HOME-584 One text for an interview
`scripts/questions prompt` SHALL print one text with every open question that is not put off to a date or a condition: the code first, the interviewer's rules, then each question with its id, as quoted data. The order SHALL be: questions that stop work, those never heard, those without context, those skipped before. It SHALL write nothing to GitHub or to a file, and say when no session reviewed the list and how many questions for another login it left out. With `--copy` it SHALL leave the clipboard alone when there is no open question.

#### Scenario: Stopped halfway
- **WHEN** the owner answered three of seven questions and the interview was collected
- **THEN** the next text holds the other four

#### Scenario: Several owners
- **WHEN** some questions name a person and no person is given
- **THEN** the call fails and names the setting

### Requirement: HOME-585 No interview is forgotten
`scripts/questions pending` SHALL name each interview of the last 14 days with owner's words after the last collected turn, and one that still goes on as live. The session-start report SHALL name them, those of the child homes included. `scripts/questions collected` SHALL record how far an interview was read.

#### Scenario: The chat went on
- **WHEN** the owner continues a chat that was collected before
- **THEN** only the turns after the collected one are pending
