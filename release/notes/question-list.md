bump: minor
### Added
- `scripts/questions`: the home's open questions for the owner, read from GitHub each time (`list`), as one text for a voice interview (`prompt --copy`), and the interviews nobody collected yet (`pending`) (HOME-583, HOME-584, HOME-585).
- The `questions` skill: when to ask and how, how to review the list, open it, collect an interview and move old questions over. Say "questions" to a session.
### Changed
- The session-start report prints counts of questions, of this home and its child homes, and uncollected interviews, in place of issue titles (HOME-019).
- `CLAUDE.md` rules 3 and 5 and the skills store a question with `home-log ask`. Voice interviews use the open list; there is no separate package. An old one-line question still works; the skill's last section moves it over.
