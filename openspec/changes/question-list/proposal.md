## Why
A question for the owner was one line inside a run's comment: no context, one per run, overwritten or lost at a release, and answered only by taking a label off. Prepared interview packages went stale or were never opened. The owner needs one current list per home that can be opened at any moment, answered in part, by voice or in the terminal, and stopped anywhere.

## What Changes
- One question is one comment on the issue of its task, never edited; one answer is a second comment that points to it. The state is computed from the comments, so nothing is prepared in advance and nothing goes stale.
- `home-log ask` is the only way to add a question, also for a long subject: one file may hold many. `home-log answer` records an answer with its source, drops a question with a reason, or puts it off. `checkpoint --question` and `finish --question` stay and post the same kind of comment, without context.
- `finish`, a release and a takeover no longer remove a question. Closing a finished tab no longer waits for the owner label.
- `scripts/questions` lists the open questions, builds the text for a voice interview, and finds interviews nobody collected by the code the text starts with.
- The `questions` skill says when to ask, how to review the list before an interview, how to collect one, and how to move old questions over.
- The session-start report prints counts instead of titles.

## Settled points
- A result to read is not a question. It stays in the final record; `term.sh park` does not store the read question of a finished run. No count of unread results is printed: nothing records what was read.
- A sign-in or a click is a normal question in a fixed shape: "Will you do <step> when you are at the computer?".
- "Later" without a date is recorded and moves the question to the end of the order; a date or a condition keeps it out of the interview until then, never out of the list.
- An issue becomes ready when no question that stops its work is open. Only the queue restarts it: it resumes the parked run, or starts a new one, never both.
- The same text is one question only while it is open. After an answer or a drop it is a new question, and the old end is printed.
- `ask` and `answer` run under the caller's own id; only `ask --park` uses the run that holds the issue.
- An interview has two more outcomes: the question needs research first, or the owner leaves the decision to an analysis.
- A comment counts as an answer only when it names the question or holds the quoted words, because agents may write with the owner's account. A review page is a source of its own.
- An interview counts as live until every voice session in the chat is closed and its record was quiet for 15 minutes.
- A parent home counts its child homes' questions with its own parser. A new question on a child's issue goes to that home's session.
- "Do it now" in an interview is a request for the collector; the interviewer only asks and notes.

## Impact
- Old one-line questions stay listed and can be answered; a home has nothing to do by hand.
- New `scripts/lib/questions.jq`, `scripts/questions`, `templates/interview-prompt.md`, `.claude/skills/questions/`; changed `scripts/home-log`, `scripts/voice-collect`, `scripts/term/term.sh`, `scripts/term/recover.sh`, `scripts/hooks/session-start`, `CLAUDE.md` rules 3 and 5, and the skills that named `checkpoint --question`.
- All clones of one home should take the release together: an older `finish` still takes the label off (the list then says `label missing`).
