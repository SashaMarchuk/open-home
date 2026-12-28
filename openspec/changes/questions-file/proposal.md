## Why
The open questions of a home are comments on many issues. The owner wants one place in the root of the home that shows the open and the answered ones, and is afraid of the one fault that makes such a list useless: a question that was answered in another chat and still stands there as open.

## What Changes
- HOME-605: `QUESTIONS.md` in the root of every home, made by `scripts/questions file` from the question comments.
- HOME-606: a question that needs a screen has the field `Look` and stands apart.
- HOME-607: `scripts/questions check` finds open questions the owner answered in a chat, and marks them.
- HOME-608: an answer can name the chat turn it was given in, and that turn is checked.

## Settled points
- The file is a copy, not a second record. A file that people and agents edit would drift from the comments, which is the fault to remove; a copy can be thrown away and made again. Git ignores it, because git holds no state.
- The check never closes a question. A small model names a turn and quotes it; the script proves the quote; a session that can judge reads the turn and records the answer.
- Only sessions in the home's own folders are read, so the words of another domain do not get into this home.
- No service and no timer of its own: the orchestrator runs the check with its own scheduler, and the start report says when it is overdue.

## Impact
- New `scripts/lib/question-check` (Python, as `voice-collect`). No home has to do anything; a home whose `launch.command` is not `claude` names a model with `questions.check_command`.
