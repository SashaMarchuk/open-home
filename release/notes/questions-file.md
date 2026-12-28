bump: minor
### Added
- `QUESTIONS.md` in the root of every home: the open questions to the owner and the archive of answered ones, each with context and references. It is a copy of the question comments, made by `scripts/questions file` at session start and after each question and answer; git ignores it (HOME-605).
- A question can name something to look at on a screen (`Look: <link>`). Such questions stand apart and stay out of a voice interview (HOME-606).
- Once an hour the orchestrator checks with a small model whether an open question was answered in another chat of the home (`scripts/questions check`). It marks the question with the owner's words and closes nothing. Turn it off with `questions.check=off`; with an assistant other than Claude Code set `questions.check_command` (HOME-607).
- The weekly Dreams run reads the week again with a larger model and counts what the hourly check missed (HOME-607).
- `home-log answer --source chat:<session>@<time>` records an answer given in a chat, after checking the quote there (HOME-608).
