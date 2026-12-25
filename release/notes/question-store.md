bump: minor
### Added
- `home-log ask <n> --file <file>`: a question for the owner is a comment of its own, with context, the question and a recommendation; one file may hold many (HOME-576, HOME-577).
- `home-log answer <id>`: records the owner's answer with its source, drops a question with a reason, or puts it off (HOME-578, HOME-579, HOME-580).
- `voice-collect --find` lists the voice interviews that start with an interview code; `--check` proves that the owner said the quoted words (HOME-581).
### Changed
- `checkpoint --question` and `finish --question` post a question comment, and refuse an issue of another home. A question stays open through `finish` and `--release`; old one-line questions stay listed and can be answered (HOME-017).
- `term.sh finished` and `close`: a stored question no longer keeps a finished tab open. `park` does not store the read question of a finished run. A resumed run whose question was answered is told to read the answer (HOME-582).
- `home-log` no longer reports success when GitHub refused to take a label off; it exits 6, and the same command again finishes the step.
